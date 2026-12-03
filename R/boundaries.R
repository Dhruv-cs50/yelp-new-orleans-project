# boundaries.R ----------------------------------------------------------
# Build the five geographic systems compared in the report and save them as
# small GeoPackages in data/boundaries/ (committed, so the report renders
# without internet access).
#
# Sources
#   Census 2020 cartographic boundary files (1:500k): place, ZCTA, tract,
#     block group. Downloaded with tigris when it is installed and the Census
#     server is reachable; otherwise read from the Census Bureau's own CitySDK
#     GeoJSON mirror of the same files on GitHub.
#   Neighborhood Statistical Areas (72 areas): City of New Orleans GIS
#     (portal-nolagis, dataset e7daa4c977d14e1b9e2fa4d7aff81e59), based on the
#     Greater New Orleans Community Data Center neighborhood definitions.
#   Wards (17): dissolved from the City of New Orleans voting precinct layer.
#     Precinct IDs are "ward-precinct" (e.g. "9-41A"), so the ward is the
#     number before the dash.

source("R/setup.R")

citysdk <- "https://raw.githubusercontent.com/uscensusbureau/citysdk/master/v2/GeoJSON/500k/2020"
nola_gis <- "https://raw.githubusercontent.com/bhelx/nola-neighborhood-annotation/master/data"

download_geojson <- function(url) {
  tmp <- tempfile(fileext = ".geojson")
  download.file(url, tmp, mode = "wb", quiet = TRUE)
  st_read(tmp, quiet = TRUE)
}

download_shapefile <- function(base_url, layer) {
  dir <- tempfile(); dir.create(dir)
  for (ext in c("shp", "shx", "dbf", "prj")) {
    download.file(sprintf("%s/%s/%s.%s", base_url, layer, layer, ext),
                  file.path(dir, paste0(layer, ".", ext)), mode = "wb", quiet = TRUE)
  }
  st_read(file.path(dir, paste0(layer, ".shp")), quiet = TRUE)
}

census_layer <- function(layer) {
  if (requireNamespace("tigris", quietly = TRUE)) {
    options(tigris_use_cache = TRUE)
    out <- tryCatch(
      switch(layer,
        place       = tigris::places(state = "LA", cb = TRUE, year = 2020),
        zcta        = tigris::zctas(cb = TRUE, year = 2020),
        tract       = tigris::tracts(state = "LA", county = "071", cb = TRUE, year = 2020),
        block_group = tigris::block_groups(state = "LA", county = "071", cb = TRUE, year = 2020)
      ),
      error = function(e) NULL
    )
    if (!is.null(out)) return(out)
  }
  url <- switch(layer,
    place       = file.path(citysdk, "22/place.json"),
    zcta        = file.path(citysdk, "zip-code-tabulation-area.json"),
    tract       = file.path(citysdk, "22/tract.json"),
    block_group = file.path(citysdk, "22/block-group.json")
  )
  download_geojson(url)
}

to_lonlat <- function(x) st_transform(st_make_valid(x), crs_lonlat)

# ---- New Orleans city (= Orleans Parish) -------------------------------
places <- census_layer("place") |> to_lonlat()
nola_boundary <- places |>
  filter(GEOID == "2255000") |>
  transmute(area_id = GEOID, area_name = "New Orleans")

# Louisiana places are kept so restaurants outside the city can be labelled
la_places <- places |> transmute(place_geoid = GEOID, place_name = NAME)

# ---- Census tracts and block groups (Orleans Parish = county 071) ------
tracts <- census_layer("tract") |>
  filter(str_starts(GEOID, "22071")) |>
  to_lonlat() |>
  transmute(area_id = GEOID, area_name = paste("Tract", NAME))

block_groups <- census_layer("block_group") |>
  filter(str_starts(GEOID, "22071")) |>
  to_lonlat() |>
  transmute(area_id = GEOID,
            area_name = paste0("BG ", str_sub(GEOID, 6, 11), "-", str_sub(GEOID, 12, 12)))

# ---- ZCTAs that overlap the city ---------------------------------------
zcta_all <- census_layer("zcta") |> to_lonlat()
zcta_id_col <- intersect(c("ZCTA5CE20", "ZCTA5CE10", "GEOID20", "GEOID", "NAME"), names(zcta_all))[1]
zctas <- zcta_all |>
  filter(str_starts(.data[[zcta_id_col]], "70")) |>
  transmute(area_id = .data[[zcta_id_col]], area_name = paste("ZIP", .data[[zcta_id_col]]))
# keep ZCTAs with at least 1% of their land inside the city
overlap <- st_intersection(
  st_transform(zctas, crs_projected),
  st_transform(st_geometry(nola_boundary), crs_projected)
) |>
  mutate(inside_area = as.numeric(st_area(geometry))) |>
  st_drop_geometry() |>
  select(area_id, inside_area)
zctas <- zctas |>
  mutate(total_area = as.numeric(st_area(st_transform(geometry, crs_projected)))) |>
  inner_join(overlap, by = "area_id") |>
  filter(inside_area / total_area >= 0.01) |>
  select(area_id, area_name)
rm(zcta_all)

# ---- Neighborhood Statistical Areas ------------------------------------
nsa <- download_shapefile(nola_gis, "neighborhoods")
if (is.na(st_crs(nsa))) st_crs(nsa) <- crs_lonlat
nsa <- nsa |>
  to_lonlat() |>
  transmute(area_id = neigh_id, area_name = str_to_title(gnocdc_lab)) |>
  mutate(area_name = str_replace_all(area_name,
                                     c("\\bSt\\.? " = "St. ", "\\bB\\. W\\." = "B.W.",
                                       "\\bU\\.s\\." = "U.S.", "\\bIi\\b" = "II")))

# ---- Wards (dissolved voting precincts) --------------------------------
precincts <- download_shapefile(nola_gis, "voting_precincts")
if (is.na(st_crs(precincts))) st_crs(precincts) <- crs_lonlat
wards <- precincts |>
  to_lonlat() |>
  mutate(ward = as.integer(str_extract(PRECINCTID, "^\\d+"))) |>
  group_by(ward) |>
  summarise(.groups = "drop") |>
  st_make_valid() |>
  transmute(area_id = sprintf("W%02d", ward), area_name = paste("Ward", ward))

# ---- Save ---------------------------------------------------------------
layers <- list(
  nola_boundary = nola_boundary, la_places = la_places, zcta = zctas,
  tract = tracts, block_group = block_groups, nsa = nsa, ward = wards
)
iwalk(layers, function(x, nm) {
  st_write(x, file.path(paths$boundaries, paste0(nm, ".gpkg")),
           delete_dsn = TRUE, quiet = TRUE)
})

tibble(layer = names(layers), features = map_int(layers, nrow)) |> print()
