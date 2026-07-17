# =============================================================================
# 01b_descriptive_table.R
# PURPOSE: Generate per-trait descriptive comparison table (NT vs Threatened)
#          Wilcoxon rank-sum test + Cliff's delta on OBSERVED data only
# OUTPUT:  output/tables/descriptive_cv_table.csv
# AUTHOR:  R.L. Tremblay
# DATE:    2026-03-21
# =============================================================================

source("R/00_config.R")
library(readr)
library(dplyr)
library(effsize)   # install.packages("effsize") if needed

dat <- read_csv("data/processed/orchid_clean.csv", show_col_types = FALSE)

message(">> n species loaded: ", nrow(dat))
message(">> Group counts:")
print(table(dat$riesgo))

results <- lapply(FLORAL_CV_TRAITS, function(v) {

  nt <- dat[[v]][dat$riesgo == "Not_Threatened"] |> na.omit()
  t  <- dat[[v]][dat$riesgo == "Threatened"]     |> na.omit()

  wt <- wilcox.test(nt, t, exact = FALSE)
  cd <- cliff.delta(nt, t)   # positive = NT stochastically > T

  tibble(
    trait        = v,
    median_NT    = round(median(nt), 3),
    iqr_NT_lo    = round(quantile(nt, 0.25), 3),
    iqr_NT_hi    = round(quantile(nt, 0.75), 3),
    n_NT         = length(nt),
    median_T     = round(median(t),  3),
    iqr_T_lo     = round(quantile(t,  0.25), 3),
    iqr_T_hi     = round(quantile(t,  0.75), 3),
    n_T          = length(t),
    p_wilcox     = round(wt$p.value, 3),
    cliffs_delta = round(cd$estimate, 3)
  )
}) |> bind_rows()

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
write_csv(results, "output/tables/descriptive_cv_table.csv")

message("\n>> Descriptive CV table written to output/tables/descriptive_cv_table.csv")
message(">> Sign convention: Cliff's delta > 0 means NT has higher CV than Threatened\n")
print(results, n = nrow(results))
