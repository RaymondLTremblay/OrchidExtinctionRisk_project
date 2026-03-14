# =============================================================================
# 04_inference.R
# =============================================================================
# PURPOSE: Biological inference -- pooled odds ratios for the best BIC model,
#          BIC-weighted sign directions across all models, and marginal
#          (univariate) models for each trait.
#
# WHY THESE THREE ANALYSES?
#   (a) Pooled ORs for the best model: the most parsimonious summary of effect
#       size and direction for reporting in the manuscript.
#   (b) BIC-weighted sign directions: checks whether the sign of each predictor
#       is stable across the full model set (not just the single best model).
#       A trait with prop_neg = 1.00 is consistently protective across ALL models.
#   (c) Marginal models: each trait fitted alone, no model selection involved.
#       These correspond directly to univariate ORs in the manuscript.
#
# NOTE ON POOLING:
#   We use binomial() (not quasibinomial()) so that mice::pool() has a proper
#   log-likelihood for Rubin's rules. The non-independence warning from glm()
#   about case weights is suppressed -- it does not affect coefficient estimates
#   or Rubin pooling.
#
# NOTE ON BEST MODEL:
#   Best features are read directly from cache/model_results_BIC.csv (first row
#   after BIC ranking). This requires 03_model_selection.R to have been run first.
#   No manual bridge fix is needed.
#
# INPUTS:  cache/imp_train.rds
#          cache/model_results_BIC.csv       (from 03_model_selection.R)
#          cache/model_selection_BIC_top4.csv (from 03_model_selection.R)
#          cache/all_preds.rds
#
# OUTPUTS: cache/pooled_or_best_model.csv    -- ORs for best BIC model
#          cache/bic_sign_direction.csv       -- BIC-weighted sign summary
#          cache/marginal_or_table.csv        -- univariate ORs per trait
#          output/tables/pooled_OR_best_model.csv
#          output/tables/BIC_sign_direction.csv
#          output/tables/marginal_OR.csv
# =============================================================================

source("R/00_config.R")

ensure_dirs()
dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)

message("\n===== 04_inference.R =====")


# -----------------------------------------------------------------------------
# SECTION 1: Load inputs
# -----------------------------------------------------------------------------
section("Loading inputs")

imp_train <- readRDS(PATH_IMP_TRAIN)
bic_tab   <- readr::read_csv(cache_path("model_results_BIC.csv"),
                              show_col_types = FALSE)
bic_top   <- readr::read_csv(cache_path("model_selection_BIC_top4.csv"),
                              show_col_types = FALSE)
all_preds <- cache_read("all_preds.rds")

stopifnot(!is.null(imp_train), nrow(bic_tab) > 0, !is.null(all_preds))

# Class weight factory (defined in 00_config.R)
train_ref    <- mice::complete(imp_train, action = 1) |>
  dplyr::mutate(riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS))
make_weights <- make_weights_factory(train_ref)


# -----------------------------------------------------------------------------
# HELPER: fit a model for each imputation and pool coefficients (Rubin's rules)
# -----------------------------------------------------------------------------
pool_coefs <- function(feats, imp_obj) {
  fits <- lapply(seq_len(imp_obj$m), function(i) {
    comp <- mice::complete(imp_obj, action = i) |>
      dplyr::select(riesgo, dplyr::all_of(feats)) |>
      dplyr::mutate(riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS))

    rp <- recipes::recipe(riesgo ~ ., data = comp) |>
      recipes::step_zv() |>
      recipes::prep()
    tr <- recipes::bake(rp, new_data = comp)
    w  <- make_weights(tr$riesgo)

    suppressWarnings(
      stats::glm(riesgo ~ ., data = tr, family = stats::binomial(), weights = w)
    )
  })

  pooled   <- mice::pool(mice::as.mira(fits))
  pool_sum <- summary(pooled, conf.int = TRUE, conf.level = 0.95)

  pool_sum |>
    dplyr::mutate(
      OR       = exp(estimate),
      OR_lower = exp(`2.5 %`),
      OR_upper = exp(`97.5 %`)
    ) |>
    dplyr::select(term, estimate, std.error, OR, OR_lower, OR_upper,
                  p.value, statistic)
}


# -----------------------------------------------------------------------------
# SECTION 2: Pooled ORs for the best BIC model
# -----------------------------------------------------------------------------
section("Pooled ORs -- best BIC model")

best_feats <- trimws(unlist(strsplit(bic_tab$features[1], "\\s*\\+\\s*")))
message("Best BIC model: ", paste(best_feats, collapse = " + "))

or_best <- pool_coefs(best_feats, imp_train)

message("\nBest model pooled ORs:")
print(or_best)

readr::write_csv(or_best, cache_path("pooled_or_best_model.csv"))
readr::write_csv(or_best, "output/tables/pooled_OR_best_model.csv")


# -----------------------------------------------------------------------------
# SECTION 3: BIC-weighted sign direction across all models
# -----------------------------------------------------------------------------
section("BIC-weighted sign directions")

message("Computing sign directions across all ", nrow(bic_tab), " models...")

sign_rows <- purrr::map_dfr(seq_len(nrow(bic_tab)), function(i) {
  feats <- trimws(unlist(strsplit(bic_tab$features[i], "\\s*\\+\\s*")))
  w     <- bic_tab$wBIC[i]
  coefs <- tryCatch(pool_coefs(feats, imp_train), error = \(e) NULL)
  if (is.null(coefs)) return(NULL)
  coefs |>
    dplyr::filter(term != "(Intercept)") |>
    dplyr::mutate(
      model = i,
      wBIC  = w,
      sign  = sign(estimate),
      term  = trimws(term)
    ) |>
    dplyr::select(model, term, estimate, sign, wBIC)
})

sign_summary <- sign_rows |>
  dplyr::group_by(term) |>
  dplyr::summarise(
    w_pos    = sum(wBIC[sign  > 0], na.rm = TRUE),
    w_neg    = sum(wBIC[sign  < 0], na.rm = TRUE),
    w_zero   = sum(wBIC[sign == 0], na.rm = TRUE),
    total_w  = sum(wBIC),
    prop_pos = w_pos / total_w,
    prop_neg = w_neg / total_w,
    .groups  = "drop"
  ) |>
  dplyr::arrange(dplyr::desc(prop_neg))

message("\nBIC-weighted sign direction (sorted by prop_neg):")
print(sign_summary, n = nrow(sign_summary))

readr::write_csv(sign_summary, cache_path("bic_sign_direction.csv"))
readr::write_csv(sign_summary, "output/tables/BIC_sign_direction.csv")


# -----------------------------------------------------------------------------
# SECTION 4: Marginal (univariate) models for each trait
# -----------------------------------------------------------------------------
section("Marginal (univariate) logistic models")

message("Fitting one model per trait...")

marginal_or <- purrr::map_dfr(all_preds, function(v) {
  coefs <- tryCatch(pool_coefs(v, imp_train), error = \(e) NULL)
  if (is.null(coefs)) {
    return(tibble::tibble(
      trait    = v,
      estimate = NA_real_,
      OR       = NA_real_,
      OR_lower = NA_real_,
      OR_upper = NA_real_,
      p.value  = NA_real_
    ))
  }
  coefs |>
    dplyr::filter(term != "(Intercept)") |>
    dplyr::mutate(trait = v) |>
    dplyr::select(trait, estimate, OR, OR_lower, OR_upper, p.value)
}) |>
  dplyr::arrange(p.value)

message("\nMarginal ORs (sorted by p-value):")
print(as.data.frame(marginal_or))

readr::write_csv(marginal_or, cache_path("marginal_or_table.csv"))
readr::write_csv(marginal_or, "output/tables/marginal_OR.csv")

message("\n>> 04_inference.R complete.")
