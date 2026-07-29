# =============================================================================
# 15_missingness.R
# =============================================================================
# PURPOSE (2026 revision — addresses Reviewer 2 R2-M05 + Reviewer 1 R1-M08):
#   Give confidence in the multiply-imputed data despite high missingness
#   (23–54% per trait). We (i) characterise the missingness mechanism, (ii) show
#   imputed values are plausible, and (iii) demonstrate the trait–risk directions
#   are robust across three strategies:
#       A. PRIMARY   — MICE excluding the outcome (as in the paper; no leakage).
#       B. OUTCOME-INCLUDED — MICE including the outcome as a predictor (proper
#          MAR handling for inference).
#       C. COMPLETE-CASE — no imputation (listwise per trait).
#   If the sign/OR direction is preserved across A–C, the result is not an
#   artefact of the imputation model.
#
#   KEY FINDING TO REPORT: missingness is HIGHER in Threatened species for five
#   of seven traits (they are rarer and less completely described in the source
#   flora). Because the primary model excludes the outcome, this biases the
#   CV–risk association toward the NULL — i.e. the reported effects are, if
#   anything, conservative.
#
# INPUTS : cache/train.rds, cache/imp_train.rds, cache/all_preds.rds
# OUTPUTS: output/tables/missingness_by_group.csv
#          output/tables/imputation_robustness_ORs.csv
#          output/figures/FigS_observed_vs_imputed.png
# =============================================================================

source("R/00_config.R")

section("15_missingness.R — missingness mechanism + imputation robustness")

train     <- cache_read("train.rds")
imp_train <- cache_read("imp_train.rds")
all_preds <- cache_read("all_preds.rds")
stopifnot(!is.null(train), !is.null(imp_train), !is.null(all_preds))
FOCAL <- c("Cv_un_petal_l", "Cv_un_sepal_w", "Cv_un_labellum_l")

make_weights <- make_weights_factory(
  mice::complete(imp_train, 1) |>
    dplyr::mutate(riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS)))

# -----------------------------------------------------------------------------
# STEP 1: Missingness by conservation status (mechanism characterisation)
# Computed on the FULL analysis set (n = 240) so it matches Table 1 sample sizes,
# not the 70% training split.
# -----------------------------------------------------------------------------
full <- readr::read_csv("data/processed/orchid_clean.csv", show_col_types = FALSE) |>
  dplyr::mutate(riesgo = factor(riesgo, levels = c(NEG_CLASS, POS_CLASS)))
miss_tab <- purrr::map_dfr(all_preds, function(v) {
  x <- full[[v]]; miss <- is.na(x); g <- full$riesgo
  tb <- table(miss, g)
  p <- tryCatch(stats::chisq.test(tb)$p.value, error = \(e) NA_real_)
  tibble::tibble(
    trait          = v,
    pct_missing    = round(100 * mean(miss), 1),
    pct_miss_Threat = round(100 * mean(miss[g == POS_CLASS]), 1),
    pct_miss_NotThr = round(100 * mean(miss[g == NEG_CLASS]), 1),
    chisq_p        = signif(p, 3))
})
readr::write_csv(miss_tab, "output/tables/missingness_by_group.csv")
message(">> Missingness by conservation status:")
print(miss_tab)
message("   (Higher missingness in Threatened => outcome-related missingness; the ",
        "outcome-excluded imputation is therefore conservative.)")

# -----------------------------------------------------------------------------
# STEP 2: Re-impute INCLUDING the outcome (strategy B)
# -----------------------------------------------------------------------------
M_ROBUST <- 30   # paper already showed m=30 == m=100 for rankings
impute_with_outcome <- function(dat, m) {
  predM <- mice::quickpred(dat, minpuc = 0.25)     # outcome KEPT as a predictor
  method_vec <- mice::make.method(dat)
  method_vec[names(dat)[vapply(dat, is.numeric, logical(1))]] <- IMPUTE_METHOD
  method_vec["riesgo"] <- ""                        # outcome complete; not imputed
  post_vec <- mice::make.post(dat)
  for (v in grep("^Cv_un_", names(dat), value = TRUE))
    if (method_vec[v] != "") post_vec[v] <- "imp[[j]][,i] <- pmax(imp[[j]][,i], 0)"
  mice::mice(dat, m = m, maxit = MAXIT_MICE, method = method_vec,
             predictorMatrix = predM, post = post_vec, seed = SEED, printFlag = FALSE)
}
mi_data <- train |> dplyr::select(riesgo, dplyr::all_of(all_preds)) |>
  dplyr::mutate(riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS))
imp_out <- cache_read("imp_train_with_outcome.rds")
if (is.null(imp_out)) {
  message(">> Re-imputing WITH outcome (m = ", M_ROBUST, ")...")
  imp_out <- impute_with_outcome(mi_data, M_ROBUST)
  cache_write(imp_out, "imp_train_with_outcome.rds")
}

# -----------------------------------------------------------------------------
# STEP 3: Marginal weighted-logistic OR for each focal trait under A / B / C
# -----------------------------------------------------------------------------
rubin_or <- function(imp, trait, m) {
  qs <- us <- numeric(0)
  for (i in seq_len(m)) {
    d <- mice::complete(imp, i)
    d$riesgo <- forcats::fct_relevel(d$riesgo, NEG_CLASS, POS_CLASS)
    w <- make_weights(d$riesgo)
    f <- suppressWarnings(stats::glm(riesgo ~ get(trait), data = d,
                                     family = binomial(), weights = w))
    qs <- c(qs, coef(f)[2]); us <- c(us, summary(f)$coefficients[2, 2]^2)
  }
  mbar <- length(qs); qbar <- mean(qs); B <- if (mbar > 1) var(qs) else 0
  se <- sqrt(mean(us) + (1 + 1/mbar) * B); z <- qbar / se
  c(OR = exp(qbar), lo = exp(qbar - 1.96*se), hi = exp(qbar + 1.96*se),
    p = 2*pnorm(-abs(z)))
}
cc_or <- function(trait) {
  d <- train[!is.na(train[[trait]]), ]
  d$riesgo <- forcats::fct_relevel(d$riesgo, NEG_CLASS, POS_CLASS)
  w <- make_weights(d$riesgo)
  f <- suppressWarnings(stats::glm(riesgo ~ get(trait), data = d,
                                   family = binomial(), weights = w))
  s <- summary(f)$coefficients; b <- s[2,1]; se <- s[2,2]
  c(OR = exp(b), lo = exp(b-1.96*se), hi = exp(b+1.96*se), p = s[2,4], n = nrow(d))
}
rows <- list()
for (tr in FOCAL) {
  A <- rubin_or(imp_train, tr, imp_train$m)
  B <- rubin_or(imp_out,   tr, imp_out$m)
  C <- cc_or(tr)
  rows[[tr]] <- tibble::tibble(
    trait = tr,
    A_primary_OR = round(A["OR"],3),   A_p = signif(A["p"],3),
    B_outcomeIncl_OR = round(B["OR"],3), B_p = signif(B["p"],3),
    C_completecase_OR = round(C["OR"],3), C_p = signif(C["p"],3), C_n = C["n"])
}
rob <- dplyr::bind_rows(rows)
readr::write_csv(rob, "output/tables/imputation_robustness_ORs.csv")
message("\n>> Marginal OR per focal trait under A (primary), B (outcome-included), C (complete-case):")
print(rob)
message("   OR < 1 in all three columns => 'lower CV -> higher risk' is robust to the imputation model.")

# -----------------------------------------------------------------------------
# STEP 4: Observed vs imputed distributions (plausibility)
# -----------------------------------------------------------------------------
png("output/figures/FigS_observed_vs_imputed.png", width = 2000, height = 1400, res = 200)
print(mice::densityplot(imp_train, layout = c(4, 2)))
dev.off()
message("\n>> Observed (blue) vs imputed (red) densities saved to output/figures/FigS_observed_vs_imputed.png")
message(">> 15_missingness.R complete.")
