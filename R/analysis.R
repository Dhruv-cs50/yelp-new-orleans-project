# analysis.R ------------------------------------------------------------
# Extracted from yelp_new_orleans_project.qmd with knitr::purl() so the
# analysis code can be read without opening the Quarto file. Run from the
# project root after R/import.R and R/clean.R.

#| label: setup
#| code-summary: "Setup: packages, paths, settings (R/setup.R)"
source("R/setup.R")
library(knitr)

fmt <- function(x, d = 0) format(round(x, d), big.mark = ",", nsmall = d)
pct <- function(x, d = 1) paste0(format(round(100 * x, d), nsmall = d), "%")

import_log   <- readRDS("data/new_orleans/import_log.rds")
city_check   <- readRDS("data/new_orleans/city_check.rds")
nola_rest    <- readRDS("data/new_orleans/restaurants_nola_boundary.rds")
cat_evidence <- readRDS("data/new_orleans/category_evidence.rds")
rest_cats    <- readRDS("data/new_orleans/restaurant_categories.rds")
selected     <- readRDS("data/new_orleans/selected_restaurants.rds")
cat_reviews  <- readRDS("data/new_orleans/category_reviews.rds")
reviews_nola <- readRDS("data/new_orleans/reviews_nola_restaurants.rds")

read_layer <- function(x) st_read(file.path(paths$boundaries, paste0(x, ".gpkg")), quiet = TRUE)
nola_boundary <- read_layer("nola_boundary")
geo_systems <- list(
  "ZIP Code Tabulation Area"      = read_layer("zcta"),
  "Census tract"                  = read_layer("tract"),
  "Census block group"            = read_layer("block_group"),
  "Neighborhood Statistical Area" = read_layer("nsa"),
  "Ward"                          = read_layer("ward")
)


## -----------------------------------------------------------------------------
#| label: import-code
#| eval: false
#| code-summary: "Import code (R/import.R, the chunked review reader)"
#| file: R/import.R
## NA


## -----------------------------------------------------------------------------
#| label: city-check
city_check$city_vs_place |>
  mutate(
    `Yelp city label` = if_else(yelp_says_nola, "New Orleans", "Other"),
    `Census boundary` = if_else(census_says_nola, "Inside New Orleans", "Outside")
  ) |>
  select(`Yelp city label`, `Census boundary`, Restaurants = restaurants) |>
  kable(caption = "Louisiana Yelp restaurants: city label versus the official boundary")


## -----------------------------------------------------------------------------
#| label: mismatches
city_check$mismatches |>
  slice_head(n = 10) |>
  kable(col.names = c("Yelp city label", "Census place containing the point", "Restaurants"),
        caption = "Most common disagreements between the label and the boundary")


## -----------------------------------------------------------------------------
#| label: clean-code
#| eval: false
#| code-summary: "Cleaning, category, and join code (R/clean.R)"
#| file: R/clean.R
## NA


## -----------------------------------------------------------------------------
#| label: fig-category-counts
#| fig-cap: "The 25 most common Yelp categories among New Orleans restaurants. Highlighted bars are the selected group."
top25 <- cat_evidence$counts |> slice_head(n = 25) |>
  mutate(selected = category %in% selected_categories)

p_cats <- ggplot(top25, aes(restaurants, fct_reorder(category, restaurants), fill = selected)) +
  geom_col() +
  geom_text(aes(label = restaurants), hjust = -0.15, size = 3.2) +
  scale_fill_manual(values = c(`TRUE` = "#C8553D", `FALSE` = "grey70"), guide = "none") +
  scale_x_continuous(expand = expansion(mult = c(0, 0.08))) +
  labs(title = "Most common categories among New Orleans restaurants",
       x = "Restaurants", y = NULL) +
  theme_report()
save_plot(p_cats, "01_category_counts", height = 7)
p_cats


## -----------------------------------------------------------------------------
#| label: fig-cooccurrence
#| fig-cap: "How often candidate morning-food categories appear on the same restaurant. Each cell shows the count and the Jaccard overlap."
candidates <- c("breakfast & brunch", "coffee & tea", "bakeries", "cafes",
                "desserts", "juice bars & smoothies", "bagels", "donuts",
                "sandwiches", "american (traditional)", "southern", "creperies")
candidates <- intersect(candidates, cat_evidence$counts$category)

pair_tbl <- rest_cats |>
  filter(category %in% candidates) |>
  inner_join(rest_cats |> filter(category %in% candidates), by = "business_id",
             suffix = c("_a", "_b"), relationship = "many-to-many") |>
  count(category_a, category_b, name = "both") |>
  left_join(cat_evidence$counts |> rename(category_a = category, n_a = restaurants), by = "category_a") |>
  left_join(cat_evidence$counts |> rename(category_b = category, n_b = restaurants), by = "category_b") |>
  mutate(jaccard = if_else(category_a == category_b, NA_real_, both / (n_a + n_b - both)))

ord <- cat_evidence$counts |> filter(category %in% candidates) |> pull(category)
p_pairs <- pair_tbl |>
  mutate(across(c(category_a, category_b), ~ factor(.x, levels = ord))) |>
  ggplot(aes(category_a, fct_rev(category_b), fill = jaccard)) +
  geom_tile(color = "white") +
  geom_text(aes(label = both), size = 3.2) +
  scale_fill_viridis_c(option = "D", na.value = "grey92", labels = label_percent()) +
  labs(title = "Category co-occurrence among morning-food candidates",
       subtitle = "Numbers = restaurants carrying both tags (diagonal = total); colour = Jaccard overlap",
       x = NULL, y = NULL, fill = "Jaccard") +
  theme_report() +
  theme(axis.text.x = element_text(angle = 40, hjust = 1))
save_plot(p_pairs, "02_category_cooccurrence", height = 7)
p_pairs


## -----------------------------------------------------------------------------
#| label: selected-tags
tag_counts <- rest_cats |>
  filter(category %in% selected_categories) |>
  count(category, name = "restaurants") |>
  arrange(desc(restaurants))

overlap_tbl <- selected |> st_drop_geometry() |>
  count(`Selected tags on the restaurant` = selected_tags, name = "Restaurants", sort = TRUE)

kable(tag_counts, col.names = c("Selected category", "New Orleans restaurants"),
      caption = "Restaurants carrying each selected tag")
kable(slice_head(overlap_tbl, n = 10),
      caption = "Most common combinations of the selected tags")


## -----------------------------------------------------------------------------
#| label: geo-boundaries-run
#| code-summary: "Run the boundary-only comparison"
#| output: false
source("R/geography_preview.R")


## -----------------------------------------------------------------------------
#| label: geo-boundaries-code
#| eval: false
#| code-summary: "Code: R/geography_preview.R"
#| file: R/geography_preview.R
## NA


## -----------------------------------------------------------------------------
#| label: tbl-geo-boundaries
kable(boundary_table, caption = "The five candidate geographic systems, boundaries only (sizes are the part inside city limits; slivers under 0.01 sq mi dropped)")


## -----------------------------------------------------------------------------
#| label: fig-geo-boundaries
#| fig-cap: "The five candidate systems over the same part of the city."
#| fig-height: 8.5
#| fig-width: 12
p


## -----------------------------------------------------------------------------
#| label: fig-nsa-reference
#| fig-cap: "The chosen system: 72 Neighborhood Statistical Areas, labeled."
#| fig-height: 8
p_nsa


## -----------------------------------------------------------------------------
#| label: geo-compare
sel_points <- selected |> select(business_id, business_name, stars, review_count)

assign_area <- function(points, areas) {
  points |>
    st_join(areas |> select(area_id, area_name), join = st_within, left = TRUE) |>
    distinct(business_id, .keep_all = TRUE)
}

geo_compare <- imap(geo_systems, function(areas, system) {
  joined <- assign_area(sel_points, areas) |> st_drop_geometry()
  per_area <- areas |> st_drop_geometry() |>
    left_join(count(joined, area_id, name = "n"), by = "area_id") |>
    mutate(n = coalesce(n, 0L))
  tibble(
    `Geographic system` = system,
    `Number of areas` = nrow(areas),
    `Restaurants assigned` = sum(!is.na(joined$area_id)),
    `Unmatched` = sum(is.na(joined$area_id)),
    `Areas with 0` = sum(per_area$n == 0),
    `Median per area` = median(per_area$n),
    `Largest area count` = max(per_area$n),
    `Areas with ≥ 5` = sum(per_area$n >= min_restaurants_per_area),
    `Restaurants in areas with ≥ 5` = pct(sum(per_area$n[per_area$n >= min_restaurants_per_area]) /
                                            sum(per_area$n))
  )
}) |> list_rbind()

write_csv(geo_compare, file.path(paths$tables, "geographic_system_comparison.csv"))
kable(geo_compare, caption = "How each geographic system divides the selected restaurants")


## -----------------------------------------------------------------------------
#| label: fig-geo-systems
#| fig-cap: "Selected restaurants per area under four geographic systems. Grey areas have none."
#| fig-height: 8
#| fig-width: 10
count_map <- function(system) {
  areas <- geo_systems[[system]]
  counts <- assign_area(sel_points, areas) |> st_drop_geometry() |> count(area_id)
  areas |> left_join(counts, by = "area_id") |>
    mutate(n = na_if(coalesce(n, 0L), 0L), system = system)
}
maps_df <- map(c("ZIP Code Tabulation Area", "Census tract", "Neighborhood Statistical Area", "Ward"),
               count_map) |> list_rbind() |> st_as_sf()

p_geo <- ggplot(maps_df) +
  geom_sf(aes(fill = n), color = "white", linewidth = 0.1) +
  geom_sf(data = nola_boundary, fill = NA, color = "grey30", linewidth = 0.3) +
  facet_wrap(~ system, ncol = 2) +
  scale_fill_viridis_c(option = "magma", direction = -1, trans = "sqrt", na.value = "grey90") +
  coord_sf(xlim = c(-90.14, -89.90), ylim = c(29.90, 30.04), datum = NA) +
  labs(title = "The same restaurants, divided four ways",
       subtitle = "Zoomed to the urban core; most of eastern New Orleans has few restaurants",
       fill = "Restaurants") +
  theme_report()
save_plot(p_geo, "03_geographic_systems", width = 10, height = 8)
p_geo


## -----------------------------------------------------------------------------
#| label: all-reviewers
all_reviewer_summary <- cat_reviews |>
  group_by(business_id) |>
  summarise(
    reviews_all = n(),
    avg_stars_all = mean(stars),
    median_stars_all = median(stars),
    .groups = "drop"
  )


## -----------------------------------------------------------------------------
#| label: reviewer-activity
reviewer_activity <- cat_reviews |> count(user_id, name = "reviews_in_group")

threshold_table <- map(c(1, 2, 3, 5, 10, 20), function(k) {
  keep <- reviewer_activity |> filter(reviews_in_group >= k)
  r <- cat_reviews |> semi_join(keep, by = "user_id")
  tibble(
    `Minimum reviews in group` = k,
    `Reviewers retained` = nrow(keep),
    `% of reviewers` = pct(nrow(keep) / nrow(reviewer_activity)),
    `Reviews retained` = nrow(r),
    `% of reviews` = pct(nrow(r) / nrow(cat_reviews)),
    `Restaurants with ≥ 5 such reviews` = sum(count(r, business_id)$n >= 5)
  )
}) |> list_rbind()

eligible_reviewers <- reviewer_activity |> filter(reviews_in_group >= reviewer_threshold)
kable(threshold_table, caption = "What different activity thresholds keep")


## -----------------------------------------------------------------------------
#| label: normalize
reviewer_baselines <- cat_reviews |>
  group_by(user_id) |>
  summarise(reviewer_mean = mean(stars), reviewer_median = median(stars),
            reviewer_reviews = n(), .groups = "drop")

cat_reviews_adj <- cat_reviews |>
  left_join(reviewer_baselines, by = "user_id") |>
  mutate(norm_mean = stars - reviewer_mean,
         norm_median = stars - reviewer_median)

eligible_adj <- cat_reviews_adj |> semi_join(eligible_reviewers, by = "user_id")

baseline_compare <- eligible_adj |>
  summarise(
    `Share of normalized scores exactly 0 (mean baseline)` = pct(mean(abs(norm_mean) < 1e-9)),
    `Share of normalized scores exactly 0 (median baseline)` = pct(mean(norm_median == 0)),
    `Distinct values (mean baseline)` = fmt(n_distinct(round(norm_mean, 6))),
    `Distinct values (median baseline)` = fmt(n_distinct(norm_median))
  ) |> pivot_longer(everything(), names_to = "Measure", values_to = "Value")
kable(baseline_compare, caption = "Mean versus median baseline among eligible reviewers")


## -----------------------------------------------------------------------------
#| label: fig-reviewer-habits
#| fig-cap: "Eligible reviewers differ a lot in how generous they are. The adjustment removes this spread."
p_habits <- reviewer_baselines |>
  semi_join(eligible_reviewers, by = "user_id") |>
  ggplot(aes(reviewer_mean)) +
  geom_histogram(binwidth = 0.1, fill = "#3A6EA5", color = "white", boundary = 0) +
  geom_vline(xintercept = mean(cat_reviews$stars), linetype = 2) +
  annotate("text", x = mean(cat_reviews$stars), y = Inf, vjust = 1.5, hjust = -0.05,
           label = "average review", size = 3.5) +
  labs(title = "How generous are frequent reviewers?",
       subtitle = paste0("Mean star rating of each reviewer with ≥ ", reviewer_threshold,
                         " reviews in the selected group"),
       x = "Reviewer's own average stars", y = "Reviewers") +
  theme_report()
save_plot(p_habits, "04_reviewer_baselines", height = 5)
p_habits


## -----------------------------------------------------------------------------
#| label: restaurant-summary
eligible_summary <- eligible_adj |>
  group_by(business_id) |>
  summarise(
    reviews_eligible = n(),
    avg_stars_eligible = mean(stars),
    avg_norm = mean(norm_mean),
    median_norm = median(norm_mean),
    .groups = "drop"
  )

# Shrinkage: restaurants with few reviews are pulled toward the group average.
# m and k are set to the median review counts, so a typical restaurant's own
# data and the prior get roughly equal weight.
group_mean_stars <- mean(cat_reviews$stars)
m_prior <- median(all_reviewer_summary$reviews_all)
k_prior <- median(eligible_summary$reviews_eligible)

restaurant_summary <- selected |>
  st_drop_geometry() |>
  select(business_id, business_name, address, latitude, longitude,
         yelp_stars = stars, is_open, selected_tags) |>
  left_join(all_reviewer_summary, by = "business_id") |>
  left_join(eligible_summary, by = "business_id") |>
  mutate(
    across(c(reviews_all, reviews_eligible), ~ coalesce(.x, 0L)),
    bayes_stars = (reviews_all * avg_stars_all + m_prior * group_mean_stars) / (reviews_all + m_prior),
    shrunk_norm = (reviews_eligible * coalesce(avg_norm, 0)) / (reviews_eligible + k_prior)
  )

ranked <- restaurant_summary |>
  filter(reviews_eligible >= 5) |>
  mutate(
    rank_raw = min_rank(desc(avg_stars_all)),
    rank_adjusted = min_rank(desc(avg_norm)),
    rank_change = rank_raw - rank_adjusted
  )
spearman <- cor(ranked$avg_stars_all, ranked$avg_norm, method = "spearman")


## -----------------------------------------------------------------------------
#| label: fig-raw-vs-adjusted
#| fig-cap: "Each point is a restaurant with at least five reviews from eligible reviewers. Red points are the largest rank changes among restaurants with at least 50 reviews."
# Movers are chosen among restaurants with at least 50 reviews (the pool that
# can enter the final ranking); below that, rank swings are mostly noise.
movers <- ranked |> filter(reviews_all >= 50) |>
  slice_max(abs(rank_change), n = 8, with_ties = FALSE)

p_scatter <- ggplot(ranked, aes(avg_stars_all, avg_norm)) +
  geom_hline(yintercept = 0, color = "grey60") +
  geom_point(aes(size = reviews_all), alpha = 0.45, color = "#3A6EA5") +
  geom_point(data = movers, size = 3, shape = 21, fill = "#C8553D", color = "black") +
  geom_text_repel(data = movers, aes(label = business_name), size = 3, max.overlaps = 20,
                  min.segment.length = 0) +
  geom_smooth(method = "lm", se = FALSE, color = "grey30", linewidth = 0.5) +
  scale_size_area(max_size = 7, labels = label_comma()) +
  labs(title = "Raw Yelp averages compared with reviewer-adjusted scores",
       x = "Average stars, all reviewers", y = "Average normalized score, eligible reviewers",
       size = "Reviews") +
  theme_report()
save_plot(p_scatter, "05_raw_vs_adjusted")
p_scatter


## -----------------------------------------------------------------------------
#| label: movers-table
movers |>
  transmute(Restaurant = business_name,
            `Avg stars (all)` = round(avg_stars_all, 2), `Reviews (all)` = reviews_all,
            `Eligible reviews` = reviews_eligible, `Avg normalized` = round(avg_norm, 2),
            `Raw rank` = rank_raw, `Adjusted rank` = rank_adjusted) |>
  kable(caption = "Restaurants whose rank changes most after reviewer normalization")


## -----------------------------------------------------------------------------
#| label: top10
final_pool <- restaurant_summary |>
  filter(reviews_all >= 50, reviews_eligible >= 5) |>
  mutate(
    pct_bayes = percent_rank(bayes_stars),
    pct_norm = percent_rank(shrunk_norm),
    best_score = (pct_bayes + pct_norm) / 2
  ) |>
  arrange(desc(best_score)) |>
  mutate(final_rank = row_number())

nsa <- geo_systems[["Neighborhood Statistical Area"]]
final_pool <- final_pool |>
  st_as_sf(coords = c("longitude", "latitude"), crs = crs_lonlat, remove = FALSE) |>
  assign_area(nsa) |>
  rename(neighborhood = area_name)

top10 <- final_pool |> filter(final_rank <= 10)

top10_tbl <- top10 |> st_drop_geometry() |>
  transmute(Rank = final_rank, Restaurant = business_name, Neighborhood = neighborhood,
            `Tags` = selected_tags,
            `Avg stars` = round(avg_stars_all, 2), Reviews = reviews_all,
            `Adjusted score` = sprintf("%+.2f", avg_norm),
            `Eligible reviews` = reviews_eligible,
            `Open in data` = if_else(is_open == 1, "Yes", "No"))
write_csv(top10_tbl, file.path(paths$tables, "top10_restaurants.csv"))
kable(top10_tbl, caption = "Top 10 breakfast, coffee, and bakery spots in New Orleans")


## -----------------------------------------------------------------------------
#| label: fig-top10-map
#| fig-cap: "Final map: the top 10 restaurants with Neighborhood Statistical Area boundaries."
#| fig-height: 8
area_ref <- final_pool |> st_drop_geometry() |> count(neighborhood, name = "ranked")
nsa_fill <- nsa |>
  left_join(selected |> st_drop_geometry() |> select(business_id) |>
              left_join(st_drop_geometry(assign_area(sel_points, nsa)), by = "business_id") |>
              count(area_name, name = "selected_n"), by = "area_name")

bb <- st_bbox(st_buffer(st_transform(top10, crs_projected), 4000)) |> st_as_sfc() |>
  st_transform(crs_lonlat) |> st_bbox()

p_top10 <- ggplot() +
  geom_sf(data = nsa_fill, aes(fill = selected_n), color = "white", linewidth = 0.3) +
  geom_sf_text(data = st_point_on_surface(nsa_fill |> filter(selected_n >= 8)),
               aes(label = str_wrap(area_name, 12)), size = 2.3, color = "grey25", lineheight = 0.85) +
  geom_sf(data = nola_boundary, fill = NA, color = "grey30", linewidth = 0.4) +
  geom_sf(data = top10, shape = 21, size = 4.5, fill = "#C8553D", color = "black", stroke = 0.7) +
  geom_label_repel(data = top10, aes(longitude, latitude,
                                     label = paste0(final_rank, ". ", business_name)),
                   size = 3, min.segment.length = 0, box.padding = 0.6, max.overlaps = 30,
                   fill = alpha("white", 0.9), label.size = 0.2) +
  scale_fill_distiller(palette = "YlGnBu", direction = 1, na.value = "grey92",
                       name = "Breakfast/coffee/\nbakery spots") +
  coord_sf(xlim = bb[c("xmin", "xmax")], ylim = bb[c("ymin", "ymax")], datum = NA) +
  labs(title = "The 10 best breakfast, coffee, and bakery spots in New Orleans",
       subtitle = "Neighborhood Statistical Areas shaded by number of selected restaurants",
       x = NULL, y = NULL) +
  theme_report()
save_plot(p_top10, "06_top10_map", width = 10, height = 8)
p_top10


## -----------------------------------------------------------------------------
#| label: area-ranking
standout_cut <- quantile(final_pool$best_score, 0.75)

area_rest <- restaurant_summary |>
  st_as_sf(coords = c("longitude", "latitude"), crs = crs_lonlat, remove = FALSE) |>
  assign_area(nsa) |>
  st_drop_geometry() |>
  left_join(final_pool |> st_drop_geometry() |> select(business_id, best_score), by = "business_id") |>
  mutate(standout = coalesce(best_score >= standout_cut, FALSE))

set.seed(2026)
boot_ci <- function(x, B = 2000) {
  if (length(x) < 2) return(c(NA, NA))
  quantile(replicate(B, mean(sample(x, replace = TRUE))), c(0.025, 0.975))
}

area_table <- area_rest |>
  filter(!is.na(area_name)) |>
  group_by(area_name) |>
  summarise(
    restaurants = n(),
    reviews = sum(reviews_all),
    mean_bayes = mean(bayes_stars, na.rm = TRUE),
    ci = list(boot_ci(bayes_stars[!is.na(bayes_stars)])),
    mean_adjusted = mean(shrunk_norm, na.rm = TRUE),
    standouts = sum(standout),
    .groups = "drop"
  ) |>
  filter(restaurants >= min_restaurants_per_area) |>
  mutate(ci_low = map_dbl(ci, 1), ci_high = map_dbl(ci, 2),
         standout_share = standouts / restaurants,
         rank_raw = min_rank(desc(mean_bayes)),
         rank_adjusted = min_rank(desc(mean_adjusted)),
         rank_standouts = min_rank(desc(standouts))) |>
  select(-ci) |>
  arrange(desc(standouts), desc(mean_adjusted))

write_csv(area_table, file.path(paths$tables, "neighborhood_ranking.csv"))

area_table |>
  slice_head(n = 12) |>
  transmute(Neighborhood = area_name, Restaurants = restaurants, Reviews = fmt(reviews),
            `Avg shrunk stars` = sprintf("%.2f (%.2f to %.2f)", mean_bayes, ci_low, ci_high),
            `Avg adjusted score` = sprintf("%+.3f", mean_adjusted),
            Standouts = standouts, `Standout share` = pct(standout_share, 0),
            `Rank: raw` = rank_raw, `Rank: adjusted` = rank_adjusted) |>
  kable(caption = "Neighborhoods ranked by number of standout spots (95% bootstrap interval for stars)")


## -----------------------------------------------------------------------------
#| label: fig-area-ranks
#| fig-cap: "Neighborhood averages with 95% bootstrap intervals. Many intervals overlap, so small differences between areas are not meaningful."
#| fig-height: 7
p_area <- area_table |>
  mutate(area_name = fct_reorder(area_name, mean_bayes)) |>
  ggplot(aes(mean_bayes, area_name)) +
  geom_vline(xintercept = group_mean_stars, linetype = 2, color = "grey50") +
  geom_errorbarh(aes(xmin = ci_low, xmax = ci_high), height = 0, color = "grey60") +
  geom_point(aes(size = restaurants, fill = mean_adjusted), shape = 21) +
  scale_fill_gradient2(low = "#B2182B", mid = "white", high = "#2166AC", midpoint = 0,
                       name = "Avg adjusted\nscore") +
  scale_size_area(max_size = 7, name = "Restaurants") +
  labs(title = "Neighborhood comparison: shrunk star average and reviewer-adjusted score",
       subtitle = paste0("Neighborhoods with at least ", min_restaurants_per_area,
                         " breakfast, coffee, or bakery restaurants; dashed line = group average"),
       x = "Average shrunk stars per restaurant", y = NULL) +
  theme_report()
save_plot(p_area, "07_neighborhood_comparison", height = 7)
p_area


## -----------------------------------------------------------------------------
#| label: session
#| code-summary: "Session information"
sessionInfo()

