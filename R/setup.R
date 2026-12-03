# setup.R ---------------------------------------------------------------
# Packages, paths, and small helpers shared by every script in R/.
# Run all scripts from the project root (the folder containing README.md).

suppressPackageStartupMessages({
  library(tidyverse)
  library(jsonlite)
  library(lubridate)
  library(sf)
  library(scales)
  library(viridis)
  library(ggrepel)
})

sf::sf_use_s2(FALSE) # planar ops are fine at city scale and avoid s2 edge errors

paths <- list(
  raw          = "data/raw",
  business_raw = "data/raw/yelp_academic_dataset_business.json",
  review_raw   = "data/raw/yelp_academic_dataset_review.json",
  nola         = "data/new_orleans",
  boundaries   = "data/boundaries",
  figures      = "figures",
  tables       = "tables"
)
for (p in c(paths$nola, paths$boundaries, paths$figures, paths$tables)) {
  dir.create(p, recursive = TRUE, showWarnings = FALSE)
}

# Projected CRS for Louisiana South (US feet). Used for area / distance work.
crs_projected <- 3452
crs_lonlat <- 4326

# The three-plus categories that define the analysis theme (lower case, as
# produced by clean_categories()). Chosen in clean.R from count and
# co-occurrence evidence; see the report for the reasoning.
selected_categories <- c("breakfast & brunch", "coffee & tea", "bakeries", "cafes")

# Minimum activity (reviews inside the selected category group) for a reviewer
# to be used in the reviewer-adjusted analysis.
reviewer_threshold <- 5

# Minimum number of selected-category restaurants for an area to be ranked.
min_restaurants_per_area <- 5

save_rds <- function(x, file) saveRDS(x, file, compress = "xz")

save_plot <- function(plot, name, width = 9, height = 6) {
  ggsave(file.path(paths$figures, paste0(name, ".png")), plot,
         width = width, height = height, dpi = 150, bg = "white")
  invisible(plot)
}

theme_report <- function() {
  theme_minimal(base_size = 12) +
    theme(
      plot.title.position = "plot",
      plot.title = element_text(face = "bold"),
      panel.grid.minor = element_blank(),
      legend.position = "right"
    )
}
