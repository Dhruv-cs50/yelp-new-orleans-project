# AI prompts and how they were refined

Tool: Claude (Anthropic), used as a coding and analysis assistant. All code was run and checked, and every number in the report comes from running the code on the full dataset, not from the AI.

> **To finish this file:** add your own follow-up prompts (anything you asked to change in the report, figures, or wording) in the same format. The instructor asked specifically for *re-prompting* examples, so the "what went wrong / how I re-prompted" lines are the important part.

## 1. Initial prompt

**Prompt:** Uploaded the assignment instructions (`Yelp_New_Orleans_Project_Instructions.qmd`) with: *"Complete this project to the best of your abilities."*

**Result:** The assistant planned the repository layout, wrote `R/setup.R`, `R/import.R`, `R/clean.R`, `R/boundaries.R`, and the Quarto report.

**What I checked / changed:** that the import code actually streams the file instead of loading it whole, and that the final numbers come from the complete dataset rather than the synthetic test file.

## 2. Problem: the environment could not download the data

**What happened:** The AI's workspace could not reach the Yelp site, the Census TIGER server, or Data.NOLA.gov.

**How it was handled:**
* Census 2020 cartographic boundary files were taken from the Census Bureau's own CitySDK GeoJSON mirror on GitHub (same 1:500k files that `tigris::places(cb = TRUE)` returns). `R/boundaries.R` still tries `tigris` first and only falls back to the mirror.
* New Orleans Neighborhood Statistical Areas and voting precincts came from a public GitHub copy of the City of New Orleans GIS export; wards were built by dissolving precincts on the ward number in `PRECINCTID` ("9-41A" → ward 9).
* The Yelp files were processed on my own computer.

**Re-prompt example:** *"Before running on the real data, test the whole pipeline on a small fake file with the same JSON structure."* → produced `tests/make_fixture.R`, which caught a `pivot_longer()` type error (mixing character and integer columns) before the real run.

## 3. Large-file import

**Prompt (paraphrased):** *"The review file is 5 GB. Don't parse all of it. Read it in chunks and only parse reviews for New Orleans restaurants."*

**Refinement:** The first idea was `stream_in(handler = ...)`, which still parses every line as JSON. The chunked `readLines()` + regex pre-filter on `business_id` parses only the matching lines, which is much faster. Review text was replaced with a word count so the saved extract is small enough to commit.

## 4. Category choice

**Prompt (paraphrased):** *"Don't just take the three most common categories; pick related ones and show co-occurrence evidence."*

**Result:** Breakfast & Brunch, Coffee & Tea, Bakeries, and Cafes, supported by a co-occurrence heat map with Jaccard overlap.

## 5. Defining "best"

**Prompt (paraphrased):** *"A restaurant with 3 reviews averaging 5.0 shouldn't beat one with 2,000 reviews averaging 4.6."*

**Result:** Bayesian (shrunk) star averages plus a shrunk reviewer-normalized score, averaged as percentile ranks, with minimums of 50 total reviews and 5 eligible-reviewer reviews.

**Re-prompt:** Asked for the mean versus median baseline choice to be justified with numbers, which produced the table showing the median baseline makes most normalized scores exactly zero.

## 6. Your additional prompts

<!-- Add more entries here, e.g.:
**Prompt:** "The top-10 map labels overlap; zoom to the French Quarter / Marigny area."
**What changed:** ...
-->
