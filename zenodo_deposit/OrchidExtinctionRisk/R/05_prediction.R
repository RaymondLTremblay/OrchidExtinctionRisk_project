# =============================================================================
# 05_prediction.R
# =============================================================================
# PURPOSE: BIC-averaged predictions on the test set + threshold analysis.
#
# APPROACH:
#   Rather than using only the single best BIC model, we average predictions
#   from all models in the Delta-BIC <= 4 confidence set, weighting each by
#   its normalised BIC weight. This propagates model-selection uncertainty
#   into the final predictions.
#
#   Imputation uncertainty is propagated by averaging predictions across all
#   m imputation pairs (train_i / test_i are always used together so that
#   the imputation model is consistent between fitting and prediction).
#
# THREE THRESHOLD RULES:
#   1. ROC (Youden's J): maximises sensitivity + specificity - 1.
#      Best for balanced assessment across both error types.
#   2. PR (max F1, constrained): maximises F1 among thresholds where
#      specificity > PR_MIN_SPEC (avoids the "flag everything" solution).
#      Best for precautionary screening (prioritise not missing Threatened).
#   3. Cost-sensitive: minimises COST_FN * FN + COST_FP * FP.
#      COST_FN = 5, COST_FP = 1 (configured in 00_config.R).
#      Best when the cost of missing a Threatened species is high.
#
# INPUTS:  cache/train.rds
#          cache/test.rds
#          cache/imp_train.rds
#          cache/imp_test.rds
#          cache/model_selection_BIC_top4.csv  (from 03_model_selection.R)
#
# OUTPUTS: cache/pred_pooled.rds
#          cache/pred_pooled.csv
#          cache/threshold_roc.txt
#          cache/threshold_pr.txt
#          cache/threshold_cost.txt
#          output/tables/test_metrics_AUC.csv
#          output/tables/threshold_comparison.csv
#
# Run time: ~3-8 min depending on M_IMPUTE and number of models in top set
# =============================================================================

source("R/00_config.R")

ensure_dirs()
dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)

message("\n===== 05_prediction.R =====")


# -----------------------------------------------------------------------------
# SECTION 1: Load data and model set
# -----------------------------------------------------------------------------
section("Loading data")

train     <- readRDS(PATH_TRAIN)
test      <- readRDS(PATH_TEST)
imp_train <- readRDS(PATH_IMP_TRAIN)
imp_test  <- readRDS(PATH_IMP_TEST)

make_weights <- make_weights_factory(
  dplyr::mutate(train, riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS))
)

bic_top <- readr::read_csv(cache_path("model_selection_BIC_top4.csv"),
                            show_col_types = FALSE) |>
  dplyr::mutate(wBIC_norm = wBIC / sum(wBIC))   # normalise within top set

stopifnot(nrow(bic_top) > 0)

models_list <- purrr::map(
  bic_top$features,
  ~ trimws(unlist(strsplit(.x, "\\s*\\+\\s*")))
)

message("Models in averaging set: ", nrow(bic_top))
message("BIC weights (normalised): ",
        paste(round(bic_top$wBIC_norm, 3), collapse = ", "))


# -----------------------------------------------------------------------------
# SECTION 2: Fit all top models across all imputations, predict on test set
# -----------------------------------------------------------------------------
section("Fitting models and predicting on test set")

pred_list <- vector("list", length(models_list))

for (m_idx in seq_along(models_list)) {
  feats   <- models_list[[m_idx]]
  w_model <- bic_top$wBIC_norm[m_idx]
  message("  Model ", m_idx, " / ", length(models_list),
          ": ", paste(feats, collapse = " + "))

  preds_imp <- vector("list", imp_train$m)

  for (i in seq_len(imp_train$m)) {

    # --- Training side ---
    comp_tr <- mice::complete(imp_train, action = i) |>
      dplyr::select(riesgo, dplyr::all_of(feats)) |>
      dplyr::mutate(riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS))

    rp <- recipes::recipe(riesgo ~ ., data = comp_tr) |>
      recipes::step_zv() |>
      recipes::prep()
    tr <- recipes::bake(rp, new_data = comp_tr)
    w  <- make_weights(tr$riesgo)

    fit <- suppressWarnings(
      stats::glm(riesgo ~ ., data = tr, family = stats::binomial(), weights = w)
    )

    # --- Test side (same imputation index, same recipe) ---
    comp_te <- mice::complete(imp_test, action = i) |>
      dplyr::select(riesgo, dplyr::all_of(feats)) |>
      dplyr::mutate(riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS))

    te <- recipes::bake(rp, new_data = comp_te)

    preds_imp[[i]] <- tibble::tibble(
      id    = seq_len(nrow(te)),
      truth = te$riesgo,
      .pred = as.numeric(stats::predict(fit, newdata = te, type = "response")),
      imp   = i,
      w_mod = w_model
    )
  }

  pred_list[[m_idx]] <- dplyr::bind_rows(preds_imp)
}

pred_all <- dplyr::bind_rows(pred_list)


# -----------------------------------------------------------------------------
# SECTION 3: Average predictions across models and imputations
# -----------------------------------------------------------------------------
section("Averaging predictions")

# Step 1: BIC-weighted model average within each imputation
pred_mi_avg <- pred_all |>
  dplyr::group_by(imp, id, truth) |>
  dplyr::summarise(.pred = sum(w_mod * .pred), .groups = "drop")

# Step 2: Average across imputations (Rubin's prediction rule)
pred_pooled <- pred_mi_avg |>
  dplyr::group_by(id, truth) |>
  dplyr::summarise(.pred = mean(.pred, na.rm = TRUE), .groups = "drop") |>
  dplyr::mutate(truth = forcats::fct_relevel(truth, NEG_CLASS, POS_CLASS))

cache_write(pred_pooled, "pred_pooled.rds")
readr::write_csv(pred_pooled, cache_path("pred_pooled.csv"))
message("Pooled predictions: ", nrow(pred_pooled), " test observations")


# -----------------------------------------------------------------------------
# SECTION 4: AUC metrics
# -----------------------------------------------------------------------------
section("AUC metrics")

roc_auc <- yardstick::roc_auc(
  pred_pooled, truth, .pred, event_level = "second")$.estimate
pr_auc  <- yardstick::pr_auc(
  pred_pooled, truth, .pred, event_level = "second")$.estimate
prev    <- mean(pred_pooled$truth == POS_CLASS)

message(sprintf("ROC-AUC = %.3f  (chance = 0.500)", roc_auc))
message(sprintf("PR-AUC  = %.3f  (naive baseline = %.3f)", pr_auc, prev))

auc_tab <- tibble::tibble(
  metric = c("ROC_AUC", "PR_AUC", "PR_naive_baseline"),
  value  = round(c(roc_auc, pr_auc, prev), 4),
  note   = c(
    "chance = 0.500",
    "values above naive baseline are informative",
    paste0("prevalence of ", POS_CLASS, " in test set")
  )
)
readr::write_csv(auc_tab, "output/tables/test_metrics_AUC.csv")
print(auc_tab)


# -----------------------------------------------------------------------------
# SECTION 5: Threshold evaluation
# -----------------------------------------------------------------------------
section("Threshold evaluation")

grid <- sort(unique(c(0, 1, pred_pooled$.pred, seq(0, 1, length.out = 2000))))

eval_grid <- purrr::map_dfr(grid, function(t) {
  pp  <- pred_pooled$.pred >= t
  TP  <- sum( pp & pred_pooled$truth == POS_CLASS)
  FP  <- sum( pp & pred_pooled$truth == NEG_CLASS)
  FN  <- sum(!pp & pred_pooled$truth == POS_CLASS)
  TN  <- sum(!pp & pred_pooled$truth == NEG_CLASS)

  prec <- if ((TP + FP) == 0) NA_real_ else TP / (TP + FP)
  rec  <- if ((TP + FN) == 0) NA_real_ else TP / (TP + FN)
  spec <- if ((TN + FP) == 0) NA_real_ else TN / (TN + FP)
  f1   <- if (is.na(prec) || is.na(rec) || (prec + rec) == 0) NA_real_
          else 2 * prec * rec / (prec + rec)

  tibble::tibble(
    threshold  = t,
    TN, FP, FN, TP,
    precision  = prec,
    recall     = rec,
    f1         = f1,
    specificity = spec,
    accuracy   = (TP + TN) / (TP + TN + FP + FN),
    youden     = rec + spec - 1,
    total_cost = COST_FN * FN + COST_FP * FP
  )
})

# Threshold 1: ROC Youden's J
t_roc  <- eval_grid |>
  dplyr::filter(is.finite(youden)) |>
  dplyr::slice_max(youden, n = 1, with_ties = FALSE) |>
  dplyr::pull(threshold)

# Threshold 2: PR max F1 (constrained: specificity > PR_MIN_SPEC)
t_pr   <- eval_grid |>
  dplyr::filter(!is.na(f1), specificity > PR_MIN_SPEC) |>
  dplyr::slice_max(f1, n = 1, with_ties = FALSE) |>
  dplyr::pull(threshold)

# Threshold 3: Cost-sensitive (minimise COST_FN * FN + COST_FP * FP)
t_cost <- eval_grid |>
  dplyr::filter(is.finite(total_cost)) |>
  dplyr::slice_min(total_cost, n = 1, with_ties = FALSE) |>
  dplyr::pull(threshold)

message(sprintf("\nThresholds:  ROC Youden = %.3f  |  PR max-F1 = %.3f  |  Cost = %.3f",
                t_roc, t_pr, t_cost))

writeLines(sprintf("%.4f", t_roc),  cache_path("threshold_roc.txt"))
writeLines(sprintf("%.4f", t_pr),   cache_path("threshold_pr.txt"))
writeLines(sprintf("%.4f", t_cost), cache_path("threshold_cost.txt"))

thr_comparison <- dplyr::bind_rows(
  dplyr::mutate(eval_grid[which.min(abs(eval_grid$threshold - t_roc)),],
                scheme = "ROC_Youden_J"),
  dplyr::mutate(eval_grid[which.min(abs(eval_grid$threshold - t_pr)),],
                scheme = "PR_maxF1"),
  dplyr::mutate(eval_grid[which.min(abs(eval_grid$threshold - t_cost)),],
                scheme = paste0("Cost_FN", COST_FN, "_FP", COST_FP))
) |>
  dplyr::select(scheme, threshold, TN, FP, FN, TP,
                precision, recall, f1, specificity, accuracy,
                youden, total_cost)

message("\nThreshold comparison:")
print(as.data.frame(thr_comparison))

readr::write_csv(thr_comparison, "output/tables/threshold_comparison.csv")

message("\n>> 05_prediction.R complete.")
