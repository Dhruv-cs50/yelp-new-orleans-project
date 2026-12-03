# make_fixture.R --------------------------------------------------------
# SYNTHETIC TEST DATA ONLY. Writes small fake files with the same JSON layout
# as the Yelp Open Dataset so the pipeline can be tested end to end without
# the 5 GB download. Nothing produced from these files appears in the report.
#
# Usage (from a scratch copy of the project):
#   Rscript tests/make_fixture.R && Rscript R/import.R && Rscript R/clean.R

suppressPackageStartupMessages({library(tidyverse); library(jsonlite); library(sf)})
set.seed(167)
dir.create("data/raw", recursive = TRUE, showWarnings = FALSE)

nsa <- st_read("data/boundaries/nsa.gpkg", quiet = TRUE)
pts_in <- st_coordinates(st_sample(nsa, 500))
pts_out <- cbind(runif(60, -90.30, -90.20), runif(60, 29.95, 30.05)) # Metairie-ish
coords <- rbind(pts_in, pts_out)
n_b <- nrow(coords)

cat_pool <- c("Breakfast & Brunch", "Coffee & Tea", "Bakeries", "Cafes", "Seafood",
              "Cajun/Creole", "Bars", "Sandwiches", "American (New)", "Desserts")
business <- tibble(
  business_id = sprintf("FIXTURE%015d", seq_len(n_b)),
  name = paste("Test Restaurant", seq_len(n_b)),
  address = "1 Test St",
  city = c(sample(c("New Orleans", "New Orleans", "NOLA", "New Orleans "), 500, TRUE),
           rep("Metairie", 60)),
  state = "LA", postal_code = "70112",
  latitude = coords[, 2], longitude = coords[, 1],
  stars = sample(seq(1, 5, 0.5), n_b, TRUE),
  review_count = 0L, is_open = 1L,
  attributes = map(seq_len(n_b), ~ list(WiFi = "u'free'")),
  categories = map_chr(seq_len(n_b), ~ paste(c("Restaurants", sample(cat_pool, sample(1:3, 1))),
                                             collapse = ", ")),
  hours = map(seq_len(n_b), ~ list(Monday = "8:0-14:0"))
)
business$categories[1:5] <- NA
business$categories[6:15] <- "Hair Salons, Beauty & Spas" # non-restaurants

users <- sprintf("USER%018d", 1:1500)
user_bias <- rnorm(length(users), 0, 0.8)
reviews <- tibble(
  review_id = sprintf("REV%019d", 1:30000),
  user_id = sample(users, 30000, TRUE, prob = rexp(length(users))),
  business_id = sample(business$business_id, 30000, TRUE)
) |>
  mutate(
    quality = business$stars[match(business_id, business$business_id)],
    stars = pmin(5, pmax(1, round(quality + user_bias[match(user_id, users)] + rnorm(n(), 0, 0.7)))),
    useful = rpois(n(), 1), funny = rpois(n(), 0.3), cool = rpois(n(), 0.5),
    text = "Synthetic review text for testing only.",
    date = format(as.POSIXct("2012-01-01") + runif(n(), 0, 3.2e8), "%Y-%m-%d %H:%M:%S")
  ) |>
  select(-quality)

jsonlite::stream_out(business, file("data/raw/yelp_academic_dataset_business.json"), verbose = FALSE)
jsonlite::stream_out(reviews, file("data/raw/yelp_academic_dataset_review.json"), verbose = FALSE)
message("Synthetic fixture written to data/raw/")
