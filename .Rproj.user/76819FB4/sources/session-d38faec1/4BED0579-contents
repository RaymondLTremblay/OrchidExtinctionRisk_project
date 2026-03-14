# =============================================================================
# 08_labellum_discrepancy_check.R
# =============================================================================
# PURPOSE: Investigate why labellum-length CV shows a positive descriptive
#          difference (Threatened > Not Threatened, p = 0.01) but a strongly
#          negative regression direction (~100% negative BIC weight).
#
# Three candidate explanations are tested:
#
#   1. TAXONOMIC / GENUS CONFOUNDING
#      Do Threatened species cluster in genera with intrinsically high
#      labellum-length CV? If so, the descriptive pattern may be a genus-
#      level artefact rather than a species-level signal.
#
#   2. MISSINGNESS PATTERN
#      Is labellum-length CV missing more often in Not Threatened species?
#      The observed (non-imputed) medians used in Table 1 could be biased
#      if the missing data mechanism differs between classes.
#
#   3. MULTIVARIATE SUPPRESSION
#      In the logistic regression, the negative coefficient for labellum-
#      length CV could emerge because it is correlated with another trait
#      (e.g. labellum width) that acts as a suppressor once controlled for.
#
# INPUTS:
#   data/processed/orchid_clean.csv   -- full Caribbean dataset (from 01_data_prep.R)
#   cache/imp_list.rds                -- list of m=100 MICE imputed datasets
#                                        (saved by 02_imputation.R if you cache them;
#                                         otherwise re-run imputation inline below)
#
# OUTPUTS (printed to console and saved to outputs/):
#   outputs/labellum_check_genus.csv       -- genus-level CV summary by class
#   outputs/labellum_check_missingness.csv -- missingness rates by class
#   outputs/labellum_check_correlation.csv -- pairwise correlations among CV traits
# =============================================================================

source("R/00_config.R")

library(dplyr)
library(tidyr)
library(readr)
library(mice) # for mids object if cached

dir.create("outputs", showWarnings = FALSE)

# ---------------------------------------------------------------------------
# LOAD DATA
# ---------------------------------------------------------------------------
dat <- read_csv("data/processed/orchid_clean.csv", show_col_types = FALSE) |>
  mutate(riesgo = factor(riesgo, levels = c("Not_Threatened", "Threatened")))

cat("\n===== LABELLUM-LENGTH CV DISCREPANCY INVESTIGATION =====\n")
cat(
  "n =",
  nrow(dat),
  " | Threatened:",
  sum(dat$riesgo == "Threatened"),
  " | Not Threatened:",
  sum(dat$riesgo == "Not_Threatened"),
  "\n\n"
)

# ---------------------------------------------------------------------------
# BASELINE: Reproduce the raw descriptive comparison (Wilcoxon)
# ---------------------------------------------------------------------------
cat("--- Baseline descriptive comparison (observed data only) ---\n")

desc_raw <- dat |>
  group_by(riesgo) |>
  summarise(
    n = n(),
    n_obs = sum(!is.na(Cv_un_labellum_l)),
    median_cv = median(Cv_un_labellum_l, na.rm = TRUE),
    iqr_cv = IQR(Cv_un_labellum_l, na.rm = TRUE),
    .groups = "drop"
  )
print(desc_raw)

wt <- wilcox.test(Cv_un_labellum_l ~ riesgo, data = dat, exact = FALSE)
cat("Wilcoxon p =", round(wt$p.value, 4), "\n\n")


# ===========================================================================
# CHECK 1: MISSINGNESS PATTERN
# Is labellum-length CV missing more often in one class?
# ===========================================================================
cat("=== CHECK 1: MISSINGNESS PATTERN ===\n")

miss_check <- dat |>
  group_by(riesgo) |>
  summarise(
    n_total = n(),
    n_missing = sum(is.na(Cv_un_labellum_l)),
    pct_miss = round(100 * n_missing / n_total, 1),
    .groups = "drop"
  )
print(miss_check)

# Chi-square test: is missingness independent of class?
miss_tab <- table(
  class = dat$riesgo,
  missing = is.na(dat$Cv_un_labellum_l)
)
ct <- chisq.test(miss_tab)
cat(
  "Chi-square test for differential missingness: p =",
  round(ct$p.value, 4),
  "\n"
)
cat(
  "  (p < 0.05 => missingness is NOT independent of class => potential bias in observed medians)\n\n"
)

write_csv(miss_check, "outputs/labellum_check_missingness.csv")


# ===========================================================================
# CHECK 2: TAXONOMIC / GENUS CONFOUNDING
# Do Threatened species cluster in genera with high labellum CV?
# Requires 'genero' column -- if not present in orchid_clean.csv, load raw data.
# ===========================================================================
cat("=== CHECK 2: GENUS-LEVEL CONFOUNDING ===\n")

# Try to load genus from raw file (it was excluded from orchid_clean.csv)
raw_cols <- tryCatch(
  read_csv("data/raw/Orchid_list_FINAL_filled.csv", show_col_types = FALSE) |>
    filter(location %in% LOCATIONS_KEEP) |>
    select(
      genero,
      riesgo_raw = matches("categoria_riesgo|riesgo"),
      Cv_un_labellum_l
    ) |>
    mutate(
      riesgo = case_when(
        riesgo_raw %in% THREATENED_CATS ~ "Threatened",
        riesgo_raw %in% NOT_THREATENED_CATS ~ "Not_Threatened",
        TRUE ~ NA_character_
      )
    ) |>
    filter(!is.na(riesgo)),
  error = function(e) {
    cat("  Raw data not found at expected path -- skipping genus check.\n")
    cat(
      "  To run this check, ensure data/raw/Orchid_list_FINAL_filled.csv exists.\n\n"
    )
    NULL
  }
)

if (!is.null(raw_cols)) {
  # Genera represented by >= 3 species in the Caribbean subset
  genus_summary <- raw_cols |>
    group_by(genero, riesgo) |>
    summarise(
      n = n(),
      median_lab_l = median(Cv_un_labellum_l, na.rm = TRUE),
      .groups = "drop"
    ) |>
    pivot_wider(
      names_from = riesgo,
      values_from = c(n, median_lab_l),
      names_sep = "_"
    ) |>
    arrange(desc(median_lab_l_Threatened))

  cat(
    "Genus-level labellum-length CV medians (top genera by Threatened median):\n"
  )
  print(head(genus_summary, 20))
  write_csv(genus_summary, "outputs/labellum_check_genus.csv")

  # How concentrated is the Threatened labellum-high signal?
  # Identify genera where Threatened median > Not Threatened median
  genus_contrast <- genus_summary |>
    filter(
      !is.na(median_lab_l_Threatened) & !is.na(median_lab_l_Not_Threatened)
    ) |>
    mutate(delta = median_lab_l_Threatened - median_lab_l_Not_Threatened) |>
    arrange(desc(delta))

  cat("\nGenera where Threatened CV > Not Threatened CV (top 10):\n")
  print(head(genus_contrast, 10))
  cat("\n")
}


# ===========================================================================
# CHECK 3: MULTIVARIATE SUPPRESSION
# Correlation among CV traits -- is labellum_l correlated with another
# predictor that may act as a suppressor in the regression?
# ===========================================================================
cat("=== CHECK 3: SUPPRESSION VIA CORRELATED TRAITS ===\n")

cv_traits <- c(
  "Cv_un_sepal_w",
  "Cv_un_sepal_l",
  "Cv_un_petal_w",
  "Cv_un_petal_l",
  "Cv_un_labellum_l",
  "Cv_un_labellum_w",
  "Cv_un_column_l"
)

# Pairwise Spearman correlations on observed (non-imputed) data
cor_mat <- cor(
  dat[, cv_traits],
  method = "spearman",
  use = "pairwise.complete.obs"
)
cat("Spearman correlation matrix (observed data, pairwise complete):\n")
print(round(cor_mat, 3))

# Focus on labellum_l correlations
cat("\nCorrelations of Cv_un_labellum_l with other CV traits:\n")
lab_cors <- sort(cor_mat["Cv_un_labellum_l", ], decreasing = TRUE)
print(round(lab_cors, 3))

write_csv(
  as.data.frame(cor_mat) |> tibble::rownames_to_column("trait"),
  "outputs/labellum_check_correlation.csv"
)

# Flag any |r| > 0.4 as potential suppression candidates
suppressors <- names(lab_cors[
  abs(lab_cors) > 0.4 & names(lab_cors) != "Cv_un_labellum_l"
])
if (length(suppressors) > 0) {
  cat(
    "\n!! Potential suppressor traits (|r| > 0.4 with labellum_l):",
    paste(suppressors, collapse = ", "),
    "\n"
  )
  cat("   These traits, once controlled for in regression, could reverse\n")
  cat("   the apparent direction of the labellum_l effect.\n\n")
} else {
  cat("\nNo strong correlates found (|r| <= 0.4 for all pairs).\n")
  cat("Suppression is unlikely to explain the discrepancy.\n\n")
}


# ===========================================================================
# CHECK 4: CLASS-CONDITIONAL PARTIAL REGRESSION
# Fit the best model (petal_l only) vs petal_l + labellum_l
# and check how the labellum_l coefficient behaves in each.
# ===========================================================================
cat(
  "=== CHECK 4: CONDITIONAL REGRESSION (single imputation, illustrative) ===\n"
)
cat("NOTE: This uses a single MICE imputation for illustration only.\n")
cat("      The main results use Rubin's rules over m=100 imputations.\n\n")

set.seed(SEED)
imp1 <- mice(
  dat[, c("riesgo", cv_traits)],
  m = 1,
  printFlag = FALSE,
  method = "pmm"
)
dat_imp <- complete(imp1, 1) |>
  mutate(riesgo_bin = as.numeric(riesgo == "Threatened"))

# Univariate: labellum_l only
m_uni <- glm(riesgo_bin ~ Cv_un_labellum_l, data = dat_imp, family = binomial)
cat("Univariate model (labellum_l only):\n")
cat(
  "  coef =",
  round(coef(m_uni)["Cv_un_labellum_l"], 4),
  "| OR =",
  round(exp(coef(m_uni)["Cv_un_labellum_l"]), 3),
  "| p =",
  round(summary(m_uni)$coefficients["Cv_un_labellum_l", 4], 4),
  "\n\n"
)

# Bivariate: best model (petal_l) + labellum_l
m_biv <- glm(
  riesgo_bin ~ Cv_un_petal_l + Cv_un_labellum_l,
  data = dat_imp,
  family = binomial
)
cat("Bivariate model (petal_l + labellum_l):\n")
print(round(summary(m_biv)$coefficients[, c(1, 2, 4)], 4))
cat("\n")

# Bivariate: labellum_l + labellum_w (the most likely suppressor pair)
if ("Cv_un_labellum_w" %in% suppressors) {
  m_lab_pair <- glm(
    riesgo_bin ~ Cv_un_labellum_l + Cv_un_labellum_w,
    data = dat_imp,
    family = binomial
  )
  cat("Bivariate model (labellum_l + labellum_w):\n")
  print(round(summary(m_lab_pair)$coefficients[, c(1, 2, 4)], 4))
  cat("\n")
}

cat("=== SUMMARY ===\n")
cat(
  "If Check 1 (missingness) shows p < 0.05: the observed median in Threatened\n"
)
cat(
  "  is upwardly biased by non-random missingness. Report this explicitly.\n\n"
)
cat("If Check 2 (genus) shows 1-2 genera drive the Threatened signal: the\n")
cat(
  "  descriptive pattern is a genus-level artefact, not a species-level effect.\n\n"
)
cat(
  "If Check 3 (correlation) flags a suppressor AND Check 4 shows the univariate\n"
)
cat(
  "  coefficient is positive: the negative regression direction is a suppression\n"
)
cat("  artefact and the Discussion paragraph should say so more precisely.\n\n")
cat("If all checks are negative: the discrepancy is genuine and the current\n")
cat("  Discussion explanation (confounding at the descriptive stage) stands.\n")
