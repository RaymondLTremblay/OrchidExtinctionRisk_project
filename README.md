# OrchidExtinctionRisk

Reproducible analysis pipeline, derived data, and figures for:

> **Inherently at Risk: Low floral morphological variability predicts conservation risk.**
> Tremblay RL, Leon-Rodríguez A, Colon-Miranda JD, Melendez Hebib V.
> *Cambridge Prisms: Extinction* (manuscript EXT-2026-0015).

The study tests whether reduced **within-species floral morphological variability**
— species-level coefficients of variation (CV) for seven floral dimensions —
is associated with higher conservation risk in Caribbean orchids (*n* = 240 species).
The pipeline uses multiple imputation (MICE, *m* = 100), class-weighted logistic
regression, complete-subset BIC model selection (127 candidate models), Monte Carlo
cross-validation (*N* = 500), a permutation test, a phylogenetic re-analysis, a
single-island-endemism covariate, and collinearity and missingness diagnostics.

**Data/code DOI (concept):** [10.5281/zenodo.21418755](https://doi.org/10.5281/zenodo.21418755) — resolves to the latest published version.

---

## Repository structure

```
OrchidExtinctionRisk/
├── R/                       # analysis scripts (run in order; see table below)
├── data/
│   ├── raw/                 # compiled source tables (see "Data provenance")
│   └── processed/           # orchid_clean.csv (CVs + status, Caribbean subset)
├── ackerman_distribution/   # island-endemism covariate extraction + island_covariate.csv
├── output/
│   ├── tables/              # all result and diagnostic CSVs
│   └── figures/             # generated figures (main + supplementary)
├── README.md
├── LICENSE                  # MIT (code)
├── LICENSE-DATA.md          # CC-BY-4.0 (data + figures) + raw-data provenance
├── CITATION.cff
└── .zenodo.json
```

> `cache/` (imputation, phylogeny, and MCCV objects) and the original Ackerman (2014)
> source PDFs are **not** included in this archive. All cache objects are regenerated
> by running the pipeline in order.

---

## Pipeline execution order

`00_config.R` is sourced automatically by every script. Steps marked **slow** are
computationally intensive (intended to run sequentially, e.g. overnight); they write
cache objects that the downstream scripts reuse.

| Step | Script | Description | Cost |
|---|---|---|---|
| 1 | `01_data_prep.R` | Load source tables, compute small-sample-corrected CVs, filter to Caribbean | fast |
| 2 | `01b_descriptive_table.R` | Table 1: median CV / IQR and Cliff's δ by status | fast |
| 3 | `02_imputation.R` | MICE (predictive mean matching), *m* = 100 imputations | **slow** |
| 4 | `03_model_selection.R` | Class-weighted logistic BIC selection across 127 subsets | moderate |
| 5 | `04_inference.R` | Sign-direction analysis and pooled marginal odds ratios (Rubin's rules) | fast |
| 6 | `05_prediction.R` | Triage-score predictions | fast |
| 7 | `05b_mccv_evaluation.R` | Monte Carlo CV (*N* = 500) + permutation test (*B* = 10,000) | **slow** |
| 8 | `06_figures.R` | Figure 2 and Figures S1–S3 | fast |
| 9 | `fig3_marginal_effects.R` | Figure 1 (marginal logistic CV curves) | fast |
| 10 | `07_priority_list.R` | Rank unassessed species by predicted risk | fast |
| 11 | `09_phylogeny.R` | Open Tree of Life phylogeny + Fritz & Purvis *D* (Table S2) | moderate |
| 12 | `10_phylo_model_selection.R` | Full 127-model BIC re-selection under phylogenetic logistic regression (Table S3) | **slow** |
| 13 | `11_glmm_robustness.R` | Class-weighted genus-random-effect GLMM (Table S4) | moderate |
| 14 | `12_phylo_coefficients.R` | phyloglm α / residual phylogenetic signal | fast |
| 15 | `13_pglmm_phylo_mixed.R` | Phylogenetic- and genus-random-effect mixed models (Table S4) | moderate |
| 16 | `14_collinearity.R` | Spearman correlation matrix + VIFs (Table S5, Figure S4) | fast |
| 17 | `15_missingness.R` | Missingness mechanism + imputation robustness (Tables S6–S7, Figure S5) | fast |
| 18 | `16_covariate_island.R` | Single-island-endemism covariate (Table S8) | moderate |
| 19 | `fig_island_adjusted.R` | Figure S6 (island-adjusted predicted probabilities) | fast |
| 20 | `18_interaction_models.R` | Targeted interaction models among leading traits (Table S9) | moderate |
| 21 | `99_compile_results.R` | Compile all model tables and results | fast |

Utility / diagnostic scripts (not part of the main sequence):
`00a_fill_australian_status.R`, `00b_clear_cache.R`,
`08_labellum_discrepancy_check.R`, and `17_cv_by_island.R` (an exploratory
CV-by-island signal analysis reported only in internal notes).

---

## Data provenance

Raw floral measurements were compiled from:

> Ackerman JD (2014) *Orchid Flora of the Greater Antilles.* Memoirs of the New York
> Botanical Garden 109. New York Botanical Garden Press, Bronx, NY.

`data/` contains **derived** quantities (species-level CVs computed from published
measurement ranges), IUCN conservation status, and geographic-range codings. The
original copyrighted flora is not redistributed. See `LICENSE-DATA.md`.

---

## Key settings (`R/00_config.R`)

- `LOCATIONS_KEEP` — regional filter (Caribbean)
- `M_IMP <- 100` — MICE imputations
- `N_MCCV <- 500` — Monte Carlo CV folds
- `B_PERM <- 10000` — permutations for the AUC null distribution
- `SEED` — random seed for reproducibility

---

## Dependencies

R (≥ 4.3). Install the required packages:

```r
install.packages(c(
  # core / tidyverse + modelling
  "mice", "dplyr", "tidyr", "purrr", "readr", "stringr", "tibble", "forcats",
  "broom", "tidymodels", "rsample", "recipes", "yardstick",
  # effect sizes, parallelism, output
  "effsize", "furrr", "future", "scales", "glue", "openxlsx",
  # figures
  "ggplot2",
  # phylogenetics
  "ape", "rotl", "phylolm", "phyr", "caper", "phytools", "lme4", "nlme"
))
```

All random processes use seeds set in `00_config.R`.

---

## License

- **Code** (`R/`, `ackerman_distribution/*.R`): MIT — see `LICENSE`.
- **Data and figures** (`data/`, `output/`, `ackerman_distribution/island_covariate.csv`):
  CC-BY-4.0 — see `LICENSE-DATA.md`.

## Citation

See `CITATION.cff`. Please cite both this archive (Zenodo concept DOI
`10.5281/zenodo.21418755`) and the associated article.
