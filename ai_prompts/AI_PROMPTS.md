# AI Prompt Log

**Tool:** Claude (Anthropic) · **Used for:** planning, R code, debugging, Git, and report writing
**Rule I followed:** every number in the report comes from code run on the full Yelp dataset, never from the AI's memory.

Each entry shows the **prompt I actually typed** (unedited), what came back, how I **re-prompted**, and a **better version** of the prompt I would use next time.

---

## At a glance

| # | Goal | Re-prompted? | Outcome |
|:-:|---|:-:|---|
| 1 | Start the whole project | ✔ | Repo structure, R scripts, report template |
| 2 | Run without RStudio | ✔ | Self-contained `Rscript` workflow |
| 3 | Steps 1–4: repo, download, filter, save RDS | ✔ | `R/import.R` saves `business_new_orleans.rds` |
| 4 | Step 6: choose and defend a geography | ✔ | 5-system comparison table + maps |
| 5 | Exact Terminal commands | ✔ | Copy-paste blocks with verified GitHub account |
| 6 | Fix errors from my Terminal | ✔ | Download, folder, .gitignore and push errors fixed |
| 7 | Final analysis checks | | Claims cross-checked against output tables |

---

## 1. Starting the project

**Prompt I used**
> *(attached the assignment `.qmd`)* Complete this project to the best of your abilities

**What came back:** a repository layout, `R/import.R`, `R/clean.R`, `R/boundaries.R`, and a Quarto report. The AI could not download Yelp data from its workspace, so it tested the pipeline on a labelled synthetic file instead of inventing results. That test caught a `pivot_longer()` type error before the real run.

**Lesson:** a one-line prompt worked as a starting point, but it hid my real constraints (no RStudio, where the data lives).

> **Better prompt:** "Using the attached instructions, build the R/Quarto project for the Yelp New Orleans assignment. I'm on a Mac without RStudio, the Yelp files will be in `~/Downloads`, and I want to run each step from Terminal. Start with Steps 1–4 and show me the code and output for each."

---

## 2. Running without RStudio

**Prompt I used**
> Where can i run it i deleted r studio, can you show me the code and the output directly, can you run it in the terminal?

**Re-prompt result:** the import script was rewritten to need only `tidyverse` and `jsonlite`, so it runs with one command:

```bash
Rscript R/import.R
```

> **Better prompt:** "I don't have RStudio. Rewrite the import step so it runs with `Rscript` from the macOS Terminal, using as few packages as possible."

---

## 3. Steps 1–4 of the assignment

**Prompt I used**
> Step 1 and 2 for Project 2:
> 1. Create a new GitHub directory
> 2. Download the large files. unzip them and load them into R
> 3. Filter for New Orleans
> 4. Save as RDS file (then you can delete the raw files if you are running out of room)
>
> this is what is required for the project can you do that for the project, that will be very helpful

**Re-prompt result:** `R/import.R` now also saves `business_new_orleans.rds` using the exact filter from the instructions (`state == "LA"`, `city == "New Orleans"`, category contains "Restaurants"). The stricter boundary-based definition stays in `clean.R`.

**Output on the full data:** 6,990,280 reviews scanned in 85 seconds; 2,261 New Orleans restaurants by city label; 574,906 reviews kept.

> **Better prompt:** "Do Steps 1–4 exactly as the instructions define them, using the instructor's filter code, and tell me which output files to expect."

---

## 4. Step 6: choosing a geographic area

**Prompt I used**
> Tell me what region you are picking and why. should be up to step 6. Point me to your github file that has the analysis (i'm expecting a table and/or a few maps)
> Step 6: Choose and defend a geographic area

**Follow-up**
> Make these changes in the project file as well

**Re-prompt result:** `R/geography_preview.R` and report section 4 compare five systems. With the real data:

| System | Areas | Areas with 0 restaurants | Median per area |
|---|--:|--:|--:|
| ZIP Code Tabulation Area | 20 | 2 | 13 |
| Census tract | 184 | 81 | 1 |
| Census block group | 440 | 283 | 0 |
| **Neighborhood Statistical Area** | **72** | **17** | **3** |
| Ward | 17 | 0 | 22 |

**Decision:** Neighborhood Statistical Areas (named, recognizable, and the right size).

> **Better prompt:** "For Step 6, compare at least ZCTAs, tracts, and Neighborhood Statistical Areas using the assignment's table columns. Recommend one, justify it against each criterion in the instructions, and add the table and maps to the `.qmd`."

---

## 5. Getting exact commands

**Prompt I used**
> Give me the exact commands for the repo and those steps that I need to perform on my mac

**Re-prompt**
> without comments, and you know my github email it's *[my GitHub email]*, and I think my username is Dhruv-cs50 please double check from our past conversations and give me the accurate commands

**Re-prompt result:** clean copy-paste command blocks with no comments, using the verified username `Dhruv-cs50`.

> **Better prompt:** "Give me copy-paste Terminal commands for macOS with no comments, one block per step. My GitHub username is Dhruv-cs50."

---

## 6. Debugging from Terminal output

I pasted Terminal output back into the chat whenever something failed. The prompts were short, so the error text carried the context:

| Prompt I used | Error | Diagnosis | Fix |
|---|---|---|---|
| "please check where the file is stored and give me the correct location" | `unzip: cannot find ... .zip` | The project zip never downloaded | — |
| "I am unable to download the project. Can you tell me how else I can do it?" | — | Download blocked | Created an empty GitHub repo; the AI pushed to it; I cloned it |
| *(pasted output)* | `mv: ... data/raw/: No such file or directory` | `data/raw/` is git-ignored, so cloning didn't create it | `mkdir -p data/raw` |
| *(pasted output)* | Yelp archive saved inside the repo | Risk of committing a 4 GB `.tar` | Added `Yelp JSON/`, `*.tar`, `*.zip`, `*.pdf` to `.gitignore` |
| *(pasted output)* | `RPC failed; curl 55 Send failure` | Large push dropped | `git config http.postBuffer 524288000` and `http.version HTTP/1.1` |

I also asked: *"Have to fill a form. I could directly download the JSON version. Is that a problem?"* The answer was that JSON is the right format, and that the form should be filled in because it is Yelp's dataset license.

> **Better habit:** paste the **full** Terminal output, including the command, every time. Partial output once made a finished command look unfinished.

---

## 7. Checking the AI's work

After the real data arrived, the AI refined its own output before I accepted it:

* **Noisy "rank movers":** the first list was dominated by restaurants with 13–55 reviews, so it was restricted to restaurants with 50+ reviews.
* **Wrong legend colour** in the raw-vs-adjusted scatter plot was fixed.
* **A claim that failed the check:** a draft said the CBD had "the lowest standout share among big areas". The table showed the French Quarter was lower (8% vs 10%), so the sentence was corrected.

---

## 8. Design decisions made with the AI

| Decision | Choice | Evidence |
|---|---|---|
| Categories | Breakfast & Brunch, Coffee & Tea, Cafes, Bakeries | Strongest co-occurring morning-food tags (85, 75, 62 shared restaurants) |
| Reviewer threshold | ≥ 5 reviews in the group | Keeps 19.3% of reviews; 485 of 566 restaurants still covered |
| Baseline | Mean, not median | Median made 49.5% of normalized scores exactly 0 |
| "Best" | Shrunk stars + shrunk adjusted score | Stops a 3-review, 5-star place from beating a 2,000-review, 4.6-star place |

---

## What I learned about prompting

1. **State constraints up front:** my OS, missing software, and where files live. Most re-prompts came from leaving these out.
2. **Quote the assignment's exact step** so the output matches what will be graded.
3. **Ask for the deliverable's form:** "a table and maps" got a better Step 6 than "tell me why".
4. **Paste full error output** instead of describing the problem.
5. **Make the AI verify claims against the data** before accepting a sentence for the report.
