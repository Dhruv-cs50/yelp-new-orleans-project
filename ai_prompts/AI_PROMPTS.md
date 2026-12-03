# AI prompts and how they were refined

Tool: Claude (Anthropic), used as a coding and analysis assistant. Every number in the report comes from running the code on the full Yelp dataset on my own Mac (import) and in Claude's workspace (analysis), not from the AI's memory.

## 1. Starting the project

**Prompt:** Uploaded the assignment file (`Yelp_New_Orleans_Project_Instructions.qmd`) with: *"Complete this project to the best of your abilities."*

**What came back:** A repository layout plus `R/setup.R`, `R/import.R`, `R/clean.R`, `R/boundaries.R`, and a Quarto report template. The AI could not reach Yelp, the Census server, or Data.NOLA.gov from its workspace, so it said so instead of inventing results, and tested the code on a clearly labelled synthetic file (`tests/make_fixture.R`).

**What that test caught:** a `pivot_longer()` error from mixing character and integer columns, fixed before the real run.

## 2. Re-prompting: "Where can I run it? I deleted RStudio"

**Prompt:** *"Where can I run it, I deleted R Studio, can you show me the code and the output directly, can you run it in the terminal?"*

**Change:** The import script was made self-contained (only `tidyverse` + `jsonlite`) so it runs with `Rscript R/import.R` from the macOS Terminal. Everything after that was run with `Rscript` and `quarto render`.

## 3. Re-prompting: narrowing to the assignment's steps

**Prompt:** *"Step 1 and 2 for Project 2: create a new GitHub directory, download the large files, unzip them and load them into R, filter for New Orleans, save as RDS file."*

**Change:** `R/import.R` now also saves `business_new_orleans.rds` using the exact filter from the instructions (city + state + "Restaurants"), in addition to the stricter boundary-based definition in `clean.R`.

## 4. Re-prompting: "Tell me what region you are picking and why"

**Prompt:** *"Tell me what region you are picking and why. Should be up to step 6. Point me to your GitHub file that has the analysis (I'm expecting a table and/or a few maps)."*

**Change:** Added `R/geography_preview.R`: a boundary-only comparison table of the five systems (areas, median size, naming) and two maps, then a scorecard justifying Neighborhood Statistical Areas. After the real data arrived, the restaurant counts per area were added (17 of 72 NSAs empty vs 81 of 184 tracts and 283 of 440 block groups).

## 5. Re-prompting: exact commands, no comments, correct account

**Prompt:** *"Give me the exact commands... without comments, my GitHub email is dhruvshah844@gmail.com and I think my username is Dhruv-cs50, please double check."*

**Change:** Commands were rewritten as copy-paste blocks with the verified username and email.

## 6. Troubleshooting with the AI

| Problem I pasted | AI's diagnosis | Fix |
|---|---|---|
| `unzip: cannot find ... yelp-new-orleans-project.zip` | The project zip had never downloaded from the chat. | I created an empty GitHub repo; Claude pushed the project to it; I cloned it. |
| `mv: ... data/raw/: No such file or directory` | `data/raw/` is git-ignored, so the folder didn't exist after cloning. | `mkdir -p data/raw` before moving the JSON files. |
| Yelp archive saved *inside* the repo folder | Risk of committing a 4 GB `.tar`. | Added `Yelp JSON/`, `*.tar`, `*.zip`, `*.pdf` to `.gitignore`; checked `git status`. |
| `error: RPC failed; curl 55 Send failure` on `git push` | Large upload dropped by the connection. | `git config http.postBuffer 524288000` and `git config http.version HTTP/1.1`, then push again. |

## 7. Refinements the AI made after seeing the real results

* **Rank "movers" were dominated by tiny restaurants** (13 to 55 reviews). Restricted the movers list to restaurants with at least 50 reviews so the discussion is about reviewer behaviour, not noise.
* **Plot legend colour was wrong** in the raw-vs-adjusted scatter (legend showed the red highlight colour). Fixed so the size legend uses the base points.
* **Claims were checked against the tables before being written.** For example, a draft said the CBD had "the lowest standout share among big areas"; the table showed the French Quarter was lower (8% vs 10%), so the sentence was corrected.

## 8. Design choices discussed with the AI

* **Categories:** chose related morning-food tags using co-occurrence counts rather than the most common categories.
* **"Best":** Bayesian-shrunk stars plus a shrunk reviewer-normalized score, with minimums of 50 reviews and 5 eligible-reviewer reviews, so a place with 3 reviews averaging 5.0 cannot beat one with 2,000 reviews averaging 4.6.
* **Mean vs median baseline:** the median baseline made 49.5% of normalized scores exactly zero (only 17 distinct values), so the mean baseline was used.
