# Where to Find the Best Breakfast, Coffee, and Bakeries in New Orleans

**Research question:** Where can a visitor find the best breakfast, coffee, and bakery spots in New Orleans, and which neighborhood is the best place to look for them?

**[View the complete rendered report](https://dhruv-cs50.github.io/yelp-new-orleans-project/)** (GitHub Pages) · [HTML file in the repo](docs/yelp_new_orleans_project.html)

## Executive summary

Using the full Yelp Open Dataset (6.99 million reviews, filtered to 2,208 restaurants inside New Orleans city limits), this project ranks 566 restaurants tagged Breakfast & Brunch, Coffee & Tea, Cafes, or Bakeries. Rankings combine Yelp star averages, review volume, and a reviewer-adjusted score that removes each reviewer's personal generosity. **The Lower Garden District is the best neighborhood to look for a great breakfast or coffee**, and Angelo Brocato, Piccola Gelateria, and Bearcat Cafe are the top three spots.

## Main findings

1. **Best neighborhood: Lower Garden District.** 10 of its 28 spots are "standouts" (36%, the highest share among neighborhoods with 20+ restaurants), and it is above average on both raw and reviewer-adjusted ratings. Bywater is the runner-up.
2. **More restaurants does not mean better restaurants.** The CBD (120 spots) and French Quarter (89) have the most options but only 10% and 8% standouts, and below-average typical ratings.
3. **Reviewer adjustment reshuffles restaurants more than neighborhoods.** Adjusted and raw rankings correlate at 0.84. Some high raw averages come from generous reviewers (Touro drops from 2nd to 15th among neighborhoods), but the leading neighborhoods stay on top.

![Top 10 map](figures/06_top10_map.png)

### Top 10 breakfast, coffee, and bakery spots

| Rank | Restaurant | Neighborhood | Avg stars | Reviews | Adjusted score |
|---:|---|---|---:|---:|---:|
| 1 | Angelo Brocato | Mid-City | 4.67 | 650 | +0.61 |
| 2 | Piccola Gelateria | West Riverside | 4.73 | 239 | +0.51 |
| 3 | Bearcat Cafe | Freret | 4.61 | 913 | +0.37 |
| 4 | Welty's Deli and Catering | Central Business District | 4.67 | 366 | +0.43 |
| 5 | Paladar 511 | Marigny | 4.52 | 522 | +0.45 |
| 6 | Parkway Bakery & Tavern | Bayou St. John | 4.47 | 2,223 | +0.34 |
| 7 | Breads on Oak Cafe & Bakery | Leonidas | 4.61 | 401 | +0.31 |
| 8 | Two Chicks Café - CBD | Central Business District | 4.59 | 330 | +0.42 |
| 9 | Surrey's Café & Juice Bar | Lower Garden District | 4.46 | 2,120 | +0.28 |
| 10 | Cafe Porche and snowbar | Central City | 4.83 | 176 | +0.62 |

The adjusted score is how many stars above their own usual rating experienced reviewers gave the restaurant.

![Neighborhood comparison](figures/07_neighborhood_comparison.png)

## Data and approach

| Step | What happens | Code |
|---|---|---|
| Import | Business file read with `jsonlite::stream_in()`; 5 GB review file scanned in 250k-line chunks, keeping only reviews for New Orleans-area restaurants; review text replaced by a word count; extracts saved as xz-compressed `.rds` | [R/import.R](R/import.R) |
| Clean | "New Orleans restaurant" = Yelp `Restaurants` tag **and** coordinates inside the Census boundary of New Orleans (Orleans Parish); Yelp `city` label used as a cross-check | [R/clean.R](R/clean.R) |
| Categories | Category field split into one row per business-category; counts and pairwise co-occurrence; inclusion rule = at least one of the four selected tags | [R/clean.R](R/clean.R) |
| Geography | Five systems compared with `sf::st_join(st_within)`: ZCTAs, Census tracts, block groups, Neighborhood Statistical Areas, wards | [R/boundaries.R](R/boundaries.R), report §4 |
| Reviewers | All-reviewer averages vs. reviewers with ≥ 5 reviews in the group; mean-baseline normalized score (stars − reviewer's own mean) | report §5 |
| Ranking | Bayesian-shrunk stars + shrunk normalized score, averaged as percentile ranks; minimum 50 reviews and 5 eligible reviews | report §6-7 |

### Selected categories and geography

* **Categories:** `breakfast & brunch` (361 restaurants), `coffee & tea` (207), `cafes` (169), `bakeries` (79). They describe one kind of trip, a morning meal or coffee stop, and are the most frequent pairings among morning-food tags: Breakfast & Brunch with Coffee & Tea on 85 restaurants, Cafes with Coffee & Tea on 75. 35% of the 566 selected restaurants carry two or more of the tags (report §3).
* **Geography:** Neighborhood Statistical Areas (NSAs), the city's 72 named neighborhoods. Five systems were compared (report §4):

| Geographic system | Number of areas | Median size (sq mi) | Smallest | Largest | How areas are named |
|---|---:|---:|---:|---:|---|
| ZIP Code Tabulation Area | 20 | 5.28 | 0.43 | 133.0 | ZIP numbers |
| Census tract | 184 | 0.30 | 0.05 | 124.8 | Numeric codes |
| Census block group | 440 | 0.11 | 0.02 | 124.8 | Numeric codes |
| **Neighborhood Statistical Area** | **72** | **0.89** | 0.06 | 66.6 | **Neighborhood names** |
| Ward | 17 | 2.30 | 0.64 | 147.8 | Ward numbers 1-17 |

  With the 566 selected restaurants joined to each system (none unmatched in any system):

| Geographic system | Areas | Areas with 0 restaurants | Median per area | Largest area | Areas with ≥ 5 |
|---|---:|---:|---:|---:|---:|
| ZIP Code Tabulation Area | 20 | 2 | 13 | 150 | 15 |
| Census tract | 184 | 81 | 1 | 118 | 28 |
| Census block group | 440 | 283 | 0 | 39 | 30 |
| **Neighborhood Statistical Area** | **72** | **17** | **3** | **120** | **27** |
| Ward | 17 | 0 | 22 | 109 | 17 |

  NSAs are named places a visitor recognizes, and they sit at a middle scale: fine enough to separate the French Quarter from the Marigny, while 27 neighborhoods (holding 89% of the restaurants) have five or more spots to compare. ZCTAs and wards are too coarse, and tracts and block groups leave most areas with zero or one restaurant.

![Five geographic systems](figures/00_geographic_systems_boundaries.png)

## Repository layout

```text
yelp-new-orleans-project/
├── README.md                        this landing page
├── yelp_new_orleans_project.qmd     full report source (Quarto)
├── docs/                            rendered HTML report (GitHub Pages)
├── R/
│   ├── setup.R                      packages, paths, shared settings
│   ├── import.R                     large-file JSON import (chunked)
│   ├── clean.R                      restaurant definition, categories, joins
│   ├── boundaries.R                 builds the five boundary layers
│   ├── geography_preview.R          Step 6 boundary comparison table + maps
│   └── analysis.R                   analysis code extracted from the .qmd
├── data/
│   ├── raw/                         Yelp JSON (NOT committed)
│   ├── new_orleans/                 filtered .rds extracts (committed)
│   └── boundaries/                  boundary GeoPackages (committed)
├── figures/                         PNG figures used in README and report
├── tables/                          CSV versions of key tables
├── tests/make_fixture.R             synthetic test data (testing only)
├── ai_prompts/AI_PROMPTS.md         AI prompts used and how they were refined
└── run_all.sh                       rebuild everything
```

## Reproducing the analysis

1. Download the Yelp Open Dataset from <https://business.yelp.com/data/resources/open-dataset/> (JSON version), extract it, and copy `yelp_academic_dataset_business.json` and `yelp_academic_dataset_review.json` into `data/raw/`.
2. Install R ≥ 4.3, Quarto ≥ 1.4, and the packages: `install.packages(c("tidyverse", "jsonlite", "lubridate", "sf", "tigris", "scales", "viridis", "ggrepel", "knitr", "rmarkdown"))`.
3. From the project root run `./run_all.sh` (or the three steps inside it).

**Why the raw data is not on GitHub:** the JSON files total about 9 GB (far above GitHub's 100 MB file limit) and are distributed under Yelp's dataset terms. The committed `.rds` extracts contain only the New Orleans restaurant records needed to render the report, without review text.

## Viewing the report on GitHub Pages

The rendered report is committed in `docs/`. In the repository's **Settings → Pages**, choose *Deploy from a branch*, branch `main`, folder `/docs`. The report is then at `https://<your-username>.github.io/<repo-name>/`.

## Data sources

* Yelp Open Dataset: <https://business.yelp.com/data/resources/open-dataset/>
* U.S. Census Bureau 2020 cartographic boundary files (place, ZCTA, tract, block group), via `tigris` or the Census Bureau's [CitySDK GeoJSON mirror](https://github.com/uscensusbureau/citysdk)
* City of New Orleans GIS: Neighborhood Statistical Areas and voting precincts (wards are dissolved from precincts)

## AI use

See [ai_prompts/AI_PROMPTS.md](ai_prompts/AI_PROMPTS.md) for the prompts used, concrete examples, and how they were refined.
