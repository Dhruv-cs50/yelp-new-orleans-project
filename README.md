# Where to Find the Best Breakfast, Coffee, and Bakeries in New Orleans

**Research question:** Where can a visitor find the best breakfast, coffee, and bakery spots in New Orleans, and which neighborhood is the best place to look for them?

> **Status:** code, boundaries, and report template are complete and tested on synthetic data. Run `./run_all.sh` on the full Yelp files, then fill in the summary, findings, and the `*_PLACEHOLDER` notes in the report.

**[View the complete rendered report](docs/yelp_new_orleans_project.html)** · GitHub Pages: `https://<your-username>.github.io/yelp-new-orleans-project/`

## Executive summary

<!-- FILL IN after the full-data run: 2-3 sentences with the headline result -->
This project uses the full Yelp Open Dataset to rank New Orleans restaurants tagged *Breakfast & Brunch*, *Coffee & Tea*, *Bakeries*, or *Cafes*. Rankings combine ordinary Yelp star averages, review volume, and a reviewer-adjusted score that removes each reviewer's personal generosity, and neighborhoods are compared using the city's 72 Neighborhood Statistical Areas.

## Main findings

<!-- FILL IN from report sections 6-7 -->
1. ...
2. ...
3. ...

![Top 10 map](figures/06_top10_map.png)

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

* **Categories:** `breakfast & brunch`, `coffee & tea`, `bakeries`, `cafes`. They describe one kind of trip (a morning meal or coffee stop) and co-occur heavily on the same businesses (report §3).
* **Geography:** Neighborhood Statistical Areas (NSAs), the city's 72 named neighborhoods. Five systems were compared (report §4):

| Geographic system | Number of areas | Median size (sq mi) | Smallest | Largest | How areas are named |
|---|---:|---:|---:|---:|---|
| ZIP Code Tabulation Area | 20 | 5.28 | 0.43 | 133.0 | ZIP numbers |
| Census tract | 184 | 0.30 | 0.05 | 124.8 | Numeric codes |
| Census block group | 440 | 0.11 | 0.02 | 124.8 | Numeric codes |
| **Neighborhood Statistical Area** | **72** | **0.89** | 0.06 | 66.6 | **Neighborhood names** |
| Ward | 17 | 2.30 | 0.64 | 147.8 | Ward numbers 1-17 |

  NSAs are named places a visitor recognizes, and they sit at a middle scale: fine enough to separate the French Quarter from the Marigny, coarse enough to hold several restaurants each. ZCTAs and wards are too coarse, and tracts and block groups split neighborhoods into pieces with only a few restaurants each.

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
