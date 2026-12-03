#!/usr/bin/env bash
# Rebuild everything from the raw Yelp files in data/raw/.
set -euo pipefail
Rscript R/import.R        # ~10-30 min: chunked scan of the 5 GB review file
Rscript R/clean.R         # restaurant definition, categories, review join
# Rscript R/boundaries.R  # optional: boundary files are already committed
quarto render yelp_new_orleans_project.qmd --output-dir docs
cp docs/yelp_new_orleans_project.html docs/index.html
