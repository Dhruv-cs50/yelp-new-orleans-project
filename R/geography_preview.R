# geography_preview.R ---------------------------------------------------
# Step 6, part 1: compare the five candidate geographic systems on their own
# (number of areas, size, naming) using only the committed boundary files.
# Part 2, the restaurant counts per area, is in the report (section 4) and
# needs the Yelp extracts from R/import.R and R/clean.R.

source("R/setup.R")

read_layer <- function(x) st_read(file.path(paths$boundaries, paste0(x, ".gpkg")), quiet = TRUE)
city <- read_layer("nola_boundary") |> st_transform(crs_projected)

systems <- tribble(
  ~layer,        ~system,                          ~names_meaningful,
  "zcta",        "ZIP Code Tabulation Area",       "ZIP numbers (e.g. 70116)",
  "tract",       "Census tract",                   "Numeric codes (e.g. Tract 33.01)",
  "block_group", "Census block group",             "Numeric codes",
  "nsa",         "Neighborhood Statistical Area",  "Neighborhood names (e.g. Marigny, Bywater)",
  "ward",        "Ward",                           "Ward numbers 1-17"
)

sq_mi <- function(x) as.numeric(x) / 27878400 # US survey ft^2 -> mi^2

boundary_table <- systems |>
  mutate(stats = map(layer, function(l) {
    areas <- read_layer(l) |> st_transform(crs_projected)
    inside <- st_intersection(areas, st_geometry(city))
    inside$size <- sq_mi(st_area(inside))
    inside <- inside[inside$size >= 0.01, ] # drop edge slivers
    city_sqmi <- sq_mi(st_area(city))
    outside <- sum(sq_mi(st_area(areas))) - sum(inside$size)
    tibble(
      `Number of areas` = nrow(areas),
      `Median size (sq mi)` = round(median(inside$size), 2),
      `Smallest (sq mi)` = round(min(inside$size), 2),
      `Largest (sq mi)` = round(max(inside$size), 2),
      `Area outside city limits (sq mi)` = round(max(outside, 0), 1)
    )
  })) |>
  unnest(stats) |>
  select(`Geographic system` = system, `Number of areas`, `Median size (sq mi)`,
         `Smallest (sq mi)`, `Largest (sq mi)`,
         `Area outside city limits (sq mi)`, `How areas are named` = names_meaningful)

write_csv(boundary_table, file.path(paths$tables, "geographic_systems_boundaries.csv"))
print(boundary_table, width = Inf)

# ---- Map: the five systems side by side, zoomed to the urban core -------
maps_df <- map2(systems$layer, systems$system, function(l, s) {
  read_layer(l) |> st_transform(crs_lonlat) |> mutate(system = s) |> select(system)
}) |> list_rbind() |> st_as_sf() |>
  mutate(system = factor(system, levels = systems$system))

core <- c(xmin = -90.14, xmax = -89.95, ymin = 29.90, ymax = 30.03)

p <- ggplot(maps_df) +
  geom_sf(fill = "grey95", color = "#3A6EA5", linewidth = 0.25) +
  geom_sf(data = st_transform(city, crs_lonlat), fill = NA, color = "grey20", linewidth = 0.5) +
  facet_wrap(~ system, ncol = 3) +
  coord_sf(xlim = core[c("xmin", "xmax")], ylim = core[c("ymin", "ymax")], datum = NA) +
  labs(title = "Five ways to divide New Orleans",
       subtitle = "Boundaries zoomed to the urban core (French Quarter, Uptown, Mid-City, Gentilly); black line = city limits",
       caption = "Sources: U.S. Census 2020 cartographic boundaries; City of New Orleans GIS") +
  theme_report() +
  theme(strip.text = element_text(face = "bold"))
save_plot(p, "00_geographic_systems_boundaries", width = 12, height = 8.5)

# ---- Map: the chosen system, labelled ---------------------------------
nsa <- read_layer("nsa")
labels <- st_point_on_surface(nsa)
p_nsa <- ggplot(nsa) +
  geom_sf(fill = "#F3EFE6", color = "#3A6EA5", linewidth = 0.3) +
  geom_sf_text(data = labels, aes(label = str_wrap(area_name, 12)),
               size = 1.9, lineheight = 0.8, color = "grey20") +
  coord_sf(xlim = core[c("xmin", "xmax")], ylim = core[c("ymin", "ymax")], datum = NA) +
  labs(title = "Chosen geography: New Orleans Neighborhood Statistical Areas",
       subtitle = "72 city-defined neighborhoods; urban core shown",
       x = NULL, y = NULL, caption = "Source: City of New Orleans GIS") +
  theme_report()
save_plot(p_nsa, "00_nsa_reference_map", width = 10, height = 8)
