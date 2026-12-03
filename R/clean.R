# clean.R ---------------------------------------------------------------
# Step 2-4: define "New Orleans restaurant", explode categories, build the
# category co-occurrence table, choose the analysis set, and join reviews.
#
# Outputs (committed):
#   data/new_orleans/restaurants_nola_boundary.rds  NOLA restaurants (official boundary)
#   data/new_orleans/restaurant_categories.rds   one row per business-category
#   data/new_orleans/selected_restaurants.rds    analysis set (sf points)
#   data/new_orleans/category_reviews.rds        reviews for the analysis set

source("R/setup.R")

business_louisiana <- readRDS(file.path(paths$nola, "business_louisiana.rds"))
reviews_nola <- readRDS(file.path(paths$nola, "reviews_nola_restaurants.rds"))
la_places <- st_read(file.path(paths$boundaries, "la_places.gpkg"), quiet = TRUE)

clean_city <- function(x) {
  x |>
    str_squish() |>
    str_to_title() |>
    str_replace_all(c("^N\\.?\\s?O\\.?$" = "New Orleans", "^Nola$" = "New Orleans",
                      "^New Orleans,?\\s?La$" = "New Orleans", "^Neworleans$" = "New Orleans"))
}

# ---- 2a. Restaurants in Louisiana, with the Yelp city label cleaned ----
la_restaurants <- business_louisiana |>
  filter(!is.na(categories),
         str_detect(categories, regex("\\bRestaurants\\b", ignore_case = TRUE))) |>
  mutate(
    city_clean = clean_city(city),
    postal_code = na_if(str_squish(postal_code), ""),
    categories = str_squish(categories),
    business_name = str_squish(name)
  ) |>
  distinct(business_id, .keep_all = TRUE)

# ---- 2b. Official boundary label from a spatial join -------------------
la_restaurant_points <- la_restaurants |>
  filter(!is.na(latitude), !is.na(longitude)) |>
  st_as_sf(coords = c("longitude", "latitude"), crs = crs_lonlat, remove = FALSE) |>
  st_join(la_places, join = st_within, left = TRUE) |>
  distinct(business_id, .keep_all = TRUE) # guard against overlapping places

city_vs_place <- la_restaurant_points |>
  st_drop_geometry() |>
  mutate(
    yelp_says_nola = city_clean == "New Orleans",
    census_says_nola = coalesce(place_name == "New Orleans", FALSE)
  ) |>
  count(yelp_says_nola, census_says_nola, name = "restaurants")

city_place_mismatches <- la_restaurant_points |>
  st_drop_geometry() |>
  filter(xor(city_clean == "New Orleans", coalesce(place_name == "New Orleans", FALSE))) |>
  count(city_label = city_clean, census_place = coalesce(place_name, "(no incorporated place)"),
        sort = TRUE, name = "restaurants")

# Definition used in the report: Yelp tags the business "Restaurants" AND its
# coordinates fall inside the Census boundary of New Orleans (Orleans Parish).
# The Yelp city label is used only as a cross-check.
new_orleans_restaurants <- la_restaurant_points |>
  filter(place_name == "New Orleans")

save_rds(new_orleans_restaurants, file.path(paths$nola, "restaurants_nola_boundary.rds"))
save_rds(list(city_vs_place = city_vs_place, mismatches = city_place_mismatches,
              la_restaurants = nrow(la_restaurants)),
         file.path(paths$nola, "city_check.rds"))

# ---- 3a. One row per business-category ---------------------------------
restaurant_categories <- new_orleans_restaurants |>
  st_drop_geometry() |>
  select(business_id, categories) |>
  separate_longer_delim(categories, delim = ",") |>
  mutate(category = str_to_lower(str_squish(categories))) |>
  filter(category != "") |>
  distinct(business_id, category) |>
  select(business_id, category)

save_rds(restaurant_categories, file.path(paths$nola, "restaurant_categories.rds"))

category_counts <- restaurant_categories |>
  filter(!category %in% c("restaurants", "food")) |>
  count(category, sort = TRUE, name = "restaurants")

# ---- 3b. Pairwise co-occurrence ----------------------------------------
top_categories <- category_counts |> slice_head(n = 40) |> pull(category)
category_pairs <- restaurant_categories |>
  filter(category %in% top_categories) |>
  inner_join(restaurant_categories |> filter(category %in% top_categories),
             by = "business_id", suffix = c("_a", "_b"),
             relationship = "many-to-many") |>
  filter(category_a < category_b) |>
  count(category_a, category_b, name = "both") |>
  left_join(category_counts |> rename(category_a = category, n_a = restaurants), by = "category_a") |>
  left_join(category_counts |> rename(category_b = category, n_b = restaurants), by = "category_b") |>
  mutate(jaccard = both / (n_a + n_b - both)) |>
  arrange(desc(both))

save_rds(list(counts = category_counts, pairs = category_pairs),
         file.path(paths$nola, "category_evidence.rds"))

# ---- 3c. Inclusion rule: at least one of the selected categories -------
selected_ids <- restaurant_categories |>
  filter(category %in% selected_categories) |>
  distinct(business_id)

selected_restaurants <- new_orleans_restaurants |>
  semi_join(selected_ids, by = "business_id") |>
  left_join(
    restaurant_categories |>
      filter(category %in% selected_categories) |>
      group_by(business_id) |>
      summarise(selected_tags = paste(sort(category), collapse = "; "),
                n_selected_tags = n(), .groups = "drop"),
    by = "business_id"
  )

save_rds(selected_restaurants, file.path(paths$nola, "selected_restaurants.rds"))

# ---- 4. Filter reviews BEFORE further work, then join ------------------
category_reviews <- reviews_nola |>
  semi_join(st_drop_geometry(selected_restaurants), by = "business_id") |>
  mutate(review_date = as_date(ymd_hms(date, quiet = TRUE)),
         review_year = year(review_date)) |>
  select(-date)

save_rds(category_reviews, file.path(paths$nola, "category_reviews.rds"))

message("NOLA restaurants: ", nrow(new_orleans_restaurants),
        " | selected: ", nrow(selected_restaurants),
        " | category reviews: ", nrow(category_reviews))
