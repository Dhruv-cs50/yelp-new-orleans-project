# import.R --------------------------------------------------------------
# Step 1: import the large Yelp JSON files and save small New Orleans
# extracts as compressed .rds files.
#
# Inputs (NOT committed, see .gitignore):
#   data/raw/yelp_academic_dataset_business.json  (~119 MB, ~150k lines)
#   data/raw/yelp_academic_dataset_review.json    (~5.3 GB, ~7.0M lines)
# Outputs (committed):
#   data/new_orleans/business_louisiana.rds   every LA business (all types)
#   data/new_orleans/reviews_nola_restaurants.rds
#   data/new_orleans/import_log.rds           timings and row counts
#
# Strategy for the 5.3 GB review file
#   Parsing every review with stream_in() is slow and needs several GB of RAM.
#   Instead the file is read 250,000 lines at a time with readLines(). For each
#   chunk the business_id is pulled out with a fixed-position regular
#   expression (cheap), only lines that belong to a New Orleans-area restaurant
#   are kept, and only those lines are parsed by jsonlite. The review text is
#   reduced to a word count before saving, which cuts the saved file by ~95%.

#
# Self-contained on purpose: needs only tidyverse + jsonlite, so it runs from
# the Terminal on a fresh R install (no RStudio, no spatial packages):
#   Rscript R/import.R

suppressPackageStartupMessages({
  library(tidyverse)
  library(jsonlite)
})

paths <- list(
  business_raw = "data/raw/yelp_academic_dataset_business.json",
  review_raw   = "data/raw/yelp_academic_dataset_review.json",
  nola         = "data/new_orleans"
)
dir.create(paths$nola, recursive = TRUE, showWarnings = FALSE)
save_rds <- function(x, file) saveRDS(x, file, compress = "xz")

stopifnot(
  "Download the Yelp Open Dataset into data/raw/ first (see README)" =
    file.exists(paths$business_raw) && file.exists(paths$review_raw)
)

import_log <- list()

# ---- 1a. Business file -------------------------------------------------
t0 <- Sys.time()
business_raw <- jsonlite::stream_in(
  file(paths$business_raw),
  pagesize = 20000,
  verbose = FALSE
)
import_log$business_seconds <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
import_log$business_rows_all <- nrow(business_raw)

business <- business_raw |>
  as_tibble() |>
  select(
    business_id, name, address, city, state, postal_code,
    latitude, longitude, stars, review_count, is_open, categories
  )

# Keep the Louisiana slice only. City filtering is done in clean.R so the
# label-versus-boundary comparison can be shown in the report.
business_louisiana <- business |> filter(state == "LA")
import_log$business_rows_la <- nrow(business_louisiana)
save_rds(business_louisiana, file.path(paths$nola, "business_louisiana.rds"))

# The assignment's Step 2/4 object: New Orleans restaurants by Yelp label.
# (clean.R later tightens this with the official city boundary.)
new_orleans_restaurants <- business_louisiana |>
  filter(
    str_detect(str_to_lower(str_squish(city)), "^new orleans"),
    !is.na(categories),
    str_detect(categories, regex("Restaurants", ignore_case = TRUE))
  ) |>
  mutate(
    postal_code = na_if(postal_code, ""),
    categories = str_squish(categories),
    business_name = str_squish(name)
  ) |>
  distinct(business_id, .keep_all = TRUE)
import_log$nola_restaurants_by_label <- nrow(new_orleans_restaurants)
save_rds(new_orleans_restaurants, file.path(paths$nola, "business_new_orleans.rds"))
print(new_orleans_restaurants |>
        summarise(number_of_restaurants = n(),
                  missing_latitude = sum(is.na(latitude)),
                  missing_longitude = sum(is.na(longitude))))

rm(business_raw); invisible(gc())

# ---- 1b. Which businesses do we need reviews for? ----------------------
# A deliberately wide net: any Louisiana business tagged Restaurants (or
# Food) whose Yelp city label mentions New Orleans or whose coordinates fall
# in a box around Orleans Parish. The precise definition is applied later
# with the official boundary, so nothing needed is lost here.
target_ids <- business_louisiana |>
  filter(
    str_detect(coalesce(categories, ""), regex("Restaurants|Food", ignore_case = TRUE)),
    str_detect(city, regex("orleans", ignore_case = TRUE)) |
      (between(latitude, 29.85, 30.20) & between(longitude, -90.20, -89.60))
  ) |>
  pull(business_id) |>
  unique()
import_log$target_businesses <- length(target_ids)

# ---- 1c. Review file, chunked ------------------------------------------
read_reviews_chunked <- function(path, keep_ids, chunk_lines = 250000) {
  con <- file(path, open = "r")
  on.exit(close(con))
  pieces <- list()
  n_read <- 0
  repeat {
    lines <- readLines(con, n = chunk_lines, warn = FALSE)
    if (length(lines) == 0) break
    n_read <- n_read + length(lines)

    ids <- str_match(lines, '"business_id":"([^"]+)"')[, 2]
    lines <- lines[ids %in% keep_ids]

    if (length(lines) > 0) {
      chunk <- jsonlite::stream_in(textConnection(lines), verbose = FALSE) |>
        as_tibble() |>
        transmute(
          review_id, user_id, business_id,
          stars = as.integer(stars),
          date = as.character(date),
          useful = as.integer(useful),
          funny = as.integer(funny),
          cool = as.integer(cool),
          text_words = str_count(text, "\\S+")
        )
      pieces[[length(pieces) + 1]] <- chunk
    }
    message(format(n_read, big.mark = ","), " lines scanned; ",
            format(sum(map_int(pieces, nrow)), big.mark = ","), " kept")
  }
  list(reviews = bind_rows(pieces), lines_scanned = n_read)
}

t0 <- Sys.time()
review_result <- read_reviews_chunked(paths$review_raw, target_ids)
import_log$review_seconds <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
import_log$review_rows_all <- review_result$lines_scanned
import_log$review_rows_kept <- nrow(review_result$reviews)

reviews_nola <- review_result$reviews |>
  distinct(review_id, .keep_all = TRUE)

save_rds(reviews_nola, file.path(paths$nola, "reviews_nola_restaurants.rds"))

import_log$file_sizes_mb <- c(
  business_json = file.size(paths$business_raw),
  review_json = file.size(paths$review_raw),
  business_rds = file.size(file.path(paths$nola, "business_louisiana.rds")),
  review_rds = file.size(file.path(paths$nola, "reviews_nola_restaurants.rds"))
) / 1024^2
import_log$run_at <- Sys.time()
import_log$r_version <- R.version.string
save_rds(import_log, file.path(paths$nola, "import_log.rds"))

str(import_log)
