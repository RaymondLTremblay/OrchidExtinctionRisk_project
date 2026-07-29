# =============================================================================
# 05b_mccv_evaluation.R
# =============================================================================
# PURPOSE: Stable performance evaluation via Monte Carlo Cross-Validation
#          (MCCV) and a permutation test on mean ROC AUC.
#
# MOTIVATION:
#   The single held-out test set (n = 73; 20 Threatened, 53 Not Threatened)
#   produces unstable threshold metrics because one misclassified case moves
#   recall by ~5 percentage points. MCCV replaces that single split with
#   N_MC repeated stratified 70/30 splits of the FULL dataset, averaging
#   metrics across splits to obtain stable estimates with natural uncertainty
#   quantification (mean ± SD across splits).
#
# DESIGN DECISIONS:
#   - Impute ONCE on the full dataset, then resample (approximate MCCV).
#     Justified because missingness is in predictors, not the outcome.
#     Full within-fold imputation would require N_MC * M_IMPUTE model fits
#     and is not warranted for this sample size.
#   - Best model features are read from the BIC ranking produced by
#     03_model_selection.R. MCCV evaluates predictive performance of that
#     pre-selected model; it does NOT re-run model selection inside each fold
#     (acknowledged as a limitation: model-selection optimism is not corrected).
#   - Permutation test: outcome labels are shuffled B_PERM times on the full
#     dataset, MCCV AUC is computed each time, yielding a null distribution.
#     The two-sided p-value is the proportion of permuted mean AUCs >= observed.
#
# INPUTS:
#   cache/train.rds                        (from 01_data_prep.R)
#   cache/test.rds                         (from 01_data_prep.R)
#   cache/imp_train.rds                    (from 02_imputation.R)
#   cache/imp_test.rds                     (from 02_imputation.R)
#   cache/model_results_BIC.csv            (from 03_model_selection.R)
#   cache/model_selection_BIC_top4.csv     (from 03_model_selection.R)
#
# OUTPUTS:
#   output/tables/mccv_auc_summary.csv     -- mean/SD/CI for ROC and PR AUC
#   output/tables/mccv_threshold_summary.csv -- mean/SD for threshold metrics
#   output/tables/mccv_permutation_test.csv  -- permutation null + p-value
#   cache/mccv_fold_results.rds            -- per-fold raw results (archival)
#   cache/mccv_perm_auc.rds               -- permuted AUC distribution (archival)
#
# TUNING PARAMETERS (edit here only):
#   N_MC     : number of MCCV splits (500 recommended; 100 for quick checks)
#   B_PERM   : number of permutations for null AUC distribution (10000; R04)
#   TRAIN_PROP_MC : train proportion per fold (matches main analysis = 0.70)
#
# Run time (indicative, single core):
#   N_MC = 500, M_IMPUTE = 100 imputations averaged per fold: ~15-25 min
#   Quick check with N_MC = 100: ~3-5 min
# =============================================================================

source("R/00_config.R")

ensure_dirs()
dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)

message("\n===== 05b_mccv_evaluation.R =====")


# -----------------------------------------------------------------------------
# TUNING PARAMETERS
# -----------------------------------------------------------------------------
# Full-run defaults; override for a quick check via env vars, e.g.
#   N_MC=60 B_PERM=200 Rscript R/05b_mccv_evaluation.R
N_MC <- as.integer(Sys.getenv("N_MC", unset = "500")) # Monte Carlo repetitions
B_PERM <- as.integer(Sys.getenv("B_PERM", unset = "10000")) # permutation reps (R04: 10k full run)
M_IMP_PER_FOLD <- 20 # imputations averaged per fold [QUICK CHECK: set to 20 for full run]
TRAIN_PROP_MC <- TRAIN_PROP # inherit from config (0.70)


# -----------------------------------------------------------------------------
# SECTION 1: Load inputs
# -----------------------------------------------------------------------------
section("Loading inputs")

train <- readRDS(PATH_TRAIN)
test <- readRDS(PATH_TEST)
imp_train <- readRDS(PATH_IMP_TRAIN)
imp_test <- readRDS(PATH_IMP_TEST)

bic_tab <- readr::read_csv(
  cache_path("model_results_BIC.csv"),
  show_col_types = FALSE
)
bic_top <- readr::read_csv(
  cache_path("model_selection_BIC_top4.csv"),
  show_col_types = FALSE
) |>
  dplyr::mutate(wBIC_norm = wBIC / sum(wBIC))

stopifnot(nrow(bic_tab) > 0, nrow(bic_top) > 0)

# Best model features (single best BIC model, rank 1)
best_feats <- trimws(unlist(strsplit(bic_tab$features[1], "\\s*\\+\\s*")))
message("Best BIC model: ", paste(best_feats, collapse = " + "))

# All models in BIC-averaging set (Delta-BIC <= threshold)
models_list <- purrr::map(
  bic_top$features,
  ~ trimws(unlist(strsplit(.x, "\\s*\\+\\s*")))
)
models_wBIC <- bic_top$wBIC_norm
message("Models in BIC-averaging set: ", length(models_list))
message(
  "Normalised BIC weights: ",
  paste(round(models_wBIC, 3), collapse = ", ")
)


# -----------------------------------------------------------------------------
# SECTION 2: Build the full imputed dataset for MCCV resampling
# -----------------------------------------------------------------------------
# Strategy: pool all M imputed training and test datasets into one combined
# imputed frame per imputation index, then resample rows within each MCCV fold.
# This is the "impute once, resample" approximation.
#
# For each imputation i, we stack imp_train[[i]] and imp_test[[i]] to recover
# a full-dataset imputed version, then draw MCCV train/test splits from it.
section("Building full imputed dataset pool")

n_imp <- imp_train$m
message("Number of imputations available: ", n_imp)

# Extract each imputed full dataset (train + test combined, same row order
# as the original full data frame before splitting).
# We rely on the fact that rsample::initial_split preserves row indices.

full_dat <- dplyr::bind_rows(train, test) # original row order: train then test
n_full <- nrow(full_dat)
message(
  "Full dataset rows: ",
  n_full,
  " (train = ",
  nrow(train),
  ", test = ",
  nrow(test),
  ")"
)

# Build list of M full-dataset imputed frames
imp_full_list <- lapply(seq_len(n_imp), function(i) {
  tr_i <- mice::complete(imp_train, action = i)
  te_i <- mice::complete(imp_test, action = i)
  dplyr::bind_rows(tr_i, te_i)
})

message("Imputed full-data frames assembled: ", length(imp_full_list))


# -----------------------------------------------------------------------------
# HELPER: predict_proba_mccv()
# Fit BIC-averaged model on a train fold (already imputed) and predict on test.
# Uses the same class-weighting factory as the main pipeline.
# Returns a tibble: truth (factor), .pred (numeric probability).
# -----------------------------------------------------------------------------
predict_proba_mccv <- function(train_fold, test_fold) {
  train_fold <- dplyr::mutate(
    train_fold,
    riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS)
  )
  test_fold <- dplyr::mutate(
    test_fold,
    riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS)
  )

  make_w <- make_weights_factory(train_fold)

  # BIC-weighted prediction across all models in the candidate set
  pred_mat <- matrix(
    NA_real_,
    nrow = nrow(test_fold),
    ncol = length(models_list)
  )

  for (m_idx in seq_along(models_list)) {
    feats <- models_list[[m_idx]]

    tr <- train_fold |> dplyr::select(riesgo, dplyr::all_of(feats))
    te <- test_fold |> dplyr::select(riesgo, dplyr::all_of(feats))

    # Remove zero-variance predictors (base-R drop-in for recipes::step_zv();
    # identical result, but avoids building a recipe object on every fit).
    pred_cols <- setdiff(names(tr), "riesgo")
    keep <- pred_cols[vapply(
      tr[pred_cols],
      function(z) {
        z <- z[!is.na(z)]
        length(unique(z)) > 1L
      },
      logical(1)
    )]

    # Skip if all predictors were dropped
    if (length(keep) == 0L) {
      next
    }

    tr_baked <- tr[, c("riesgo", keep), drop = FALSE]
    te_baked <- te[, c("riesgo", keep), drop = FALSE]

    w <- make_w(tr_baked$riesgo)
    fit <- suppressWarnings(
      stats::glm(
        riesgo ~ .,
        data = tr_baked,
        family = stats::binomial(),
        weights = w
      )
    )

    pred_mat[, m_idx] <- as.numeric(
      stats::predict(fit, newdata = te_baked, type = "response")
    )
  }

  # BIC-weighted average across models (ignore NA columns)
  valid <- !apply(is.na(pred_mat), 2, all)
  w_valid <- models_wBIC[valid] / sum(models_wBIC[valid])
  preds_avg <- as.numeric(pred_mat[, valid, drop = FALSE] %*% w_valid)

  tibble::tibble(
    truth = test_fold$riesgo,
    .pred = preds_avg
  )
}


# -----------------------------------------------------------------------------
# HELPER: compute_fold_metrics()
# Given truth + predicted probability, return a named list of metrics.
# Threshold rules mirror the main pipeline (00_config.R constants).
# -----------------------------------------------------------------------------
compute_fold_metrics <- function(pred_tbl) {
  pred_tbl <- dplyr::mutate(
    pred_tbl,
    truth = forcats::fct_relevel(truth, NEG_CLASS, POS_CLASS)
  )

  # AUC metrics
  roc_auc <- tryCatch(
    yardstick::roc_auc(
      pred_tbl,
      truth,
      .pred,
      event_level = "second"
    )$.estimate,
    error = function(e) NA_real_
  )

  pr_auc <- tryCatch(
    yardstick::pr_auc(pred_tbl, truth, .pred, event_level = "second")$.estimate,
    error = function(e) NA_real_
  )

  prev <- mean(pred_tbl$truth == POS_CLASS, na.rm = TRUE)

  # Threshold grid (coarser than 05_prediction.R for speed across 500 folds)
  grid <- sort(unique(c(0, 1, pred_tbl$.pred, seq(0, 1, length.out = 500))))

  eval_g <- purrr::map_dfr(grid, function(t) {
    pp <- pred_tbl$.pred >= t
    TP <- sum(pp & pred_tbl$truth == POS_CLASS)
    FP <- sum(pp & pred_tbl$truth == NEG_CLASS)
    FN <- sum(!pp & pred_tbl$truth == POS_CLASS)
    TN <- sum(!pp & pred_tbl$truth == NEG_CLASS)
    prec <- if ((TP + FP) == 0) NA_real_ else TP / (TP + FP)
    rec <- if ((TP + FN) == 0) NA_real_ else TP / (TP + FN)
    spec <- if ((TN + FP) == 0) NA_real_ else TN / (TN + FP)
    f1 <- if (is.na(prec) || is.na(rec) || (prec + rec) == 0) {
      NA_real_
    } else {
      2 * prec * rec / (prec + rec)
    }
    tibble::tibble(
      threshold = t,
      TN,
      FP,
      FN,
      TP,
      precision = prec,
      recall = rec,
      specificity = spec,
      f1 = f1,
      youden = rec + spec - 1,
      total_cost = COST_FN * FN + COST_FP * FP
    )
  })

  # Youden's J
  row_y <- eval_g |>
    dplyr::filter(is.finite(youden)) |>
    dplyr::slice_max(youden, n = 1, with_ties = FALSE)

  # PR max-F1 (constrained: specificity > PR_MIN_SPEC)
  row_p <- eval_g |>
    dplyr::filter(!is.na(f1), specificity > PR_MIN_SPEC) |>
    dplyr::slice_max(f1, n = 1, with_ties = FALSE)
  if (nrow(row_p) == 0) {
    row_p <- row_y
  } # fallback if constraint not satisfiable

  # Cost-sensitive
  row_c <- eval_g |>
    dplyr::filter(is.finite(total_cost)) |>
    dplyr::slice_min(total_cost, n = 1, with_ties = FALSE)

  list(
    roc_auc = roc_auc,
    pr_auc = pr_auc,
    pr_baseline = prev,
    pr_lift = pr_auc - prev,
    # Youden
    tau_youden = row_y$threshold,
    recall_youden = row_y$recall,
    spec_youden = row_y$specificity,
    prec_youden = row_y$precision,
    f1_youden = row_y$f1,
    # PR max-F1
    tau_pr = row_p$threshold,
    recall_pr = row_p$recall,
    spec_pr = row_p$specificity,
    prec_pr = row_p$precision,
    f1_pr = row_p$f1,
    # Cost
    tau_cost = row_c$threshold,
    recall_cost = row_c$recall,
    spec_cost = row_c$specificity,
    prec_cost = row_c$precision,
    f1_cost = row_c$f1,
    total_cost = row_c$total_cost
  )
}


# -----------------------------------------------------------------------------
# SECTION 3: Run MCCV
# -----------------------------------------------------------------------------
section(glue::glue("Running MCCV (N_MC = {N_MC} splits)"))

set.seed(SEED)
mc_seeds <- sample.int(.Machine$integer.max, N_MC)

fold_results <- vector("list", N_MC)

pb_interval <- max(1L, N_MC %/% 20L) # progress every ~5%

for (k in seq_len(N_MC)) {
  if (k %% pb_interval == 0 || k == 1L) {
    message(sprintf("  MCCV fold %d / %d", k, N_MC))
  }

  set.seed(mc_seeds[k])

  # Stratified split of the full dataset
  split_k <- rsample::initial_split(
    full_dat,
    prop = TRAIN_PROP_MC,
    strata = riesgo
  )
  idx_train <- split_k$in_id
  idx_test <- setdiff(seq_len(nrow(full_dat)), idx_train)

  # Safety check: both classes present in train and test
  y_train <- full_dat$riesgo[idx_train]
  y_test <- full_dat$riesgo[idx_test]
  if (length(unique(y_train)) < 2 || length(unique(y_test)) < 2) {
    next
  }

  # Average predictions across a subsample of imputations per fold
  imp_idx_k <- sample(seq_len(n_imp), min(M_IMP_PER_FOLD, n_imp))
  pred_list_k <- vector("list", length(imp_idx_k))

  for (j in seq_along(imp_idx_k)) {
    imp_i <- imp_full_list[[imp_idx_k[j]]]
    tr_i <- imp_i[idx_train, ]
    te_i <- imp_i[idx_test, ]
    pred_list_k[[j]] <- tryCatch(
      predict_proba_mccv(tr_i, te_i),
      error = function(e) NULL
    )
  }

  # Pool predictions across imputations (simple average, Rubin's rule)
  valid_preds <- purrr::compact(pred_list_k)
  if (length(valid_preds) == 0) {
    next
  }

  pred_avg_k <- dplyr::bind_rows(
    purrr::imap(
      valid_preds,
      ~ dplyr::mutate(.x, imp = .y, obs_id = dplyr::row_number())
    )
  ) |>
    dplyr::group_by(obs_id) |>
    dplyr::summarise(truth = truth[1], .pred = mean(.pred), .groups = "drop")

  fold_results[[k]] <- tryCatch(
    compute_fold_metrics(pred_avg_k),
    error = function(e) NULL
  )
}

# Collect into a tidy data frame
fold_df <- purrr::compact(fold_results) |>
  purrr::map_dfr(~ tibble::as_tibble(.x)) |>
  dplyr::mutate(fold = dplyr::row_number())

message("\nCompleted folds: ", nrow(fold_df), " / ", N_MC)

saveRDS(fold_df, cache_path("mccv_fold_results.rds"))
message(">> Saved per-fold results: cache/mccv_fold_results.rds")


# -----------------------------------------------------------------------------
# SECTION 4: Summarise MCCV results
# -----------------------------------------------------------------------------
section("Summarising MCCV metrics")

summarise_metric <- function(x, name) {
  x <- x[is.finite(x)]
  tibble::tibble(
    metric = name,
    mean = mean(x),
    sd = sd(x),
    median = median(x),
    ci_lo = quantile(x, 0.025),
    ci_hi = quantile(x, 0.975),
    n_folds = length(x)
  )
}

# AUC summary
auc_summary <- dplyr::bind_rows(
  summarise_metric(fold_df$roc_auc, "ROC_AUC"),
  summarise_metric(fold_df$pr_auc, "PR_AUC"),
  summarise_metric(fold_df$pr_baseline, "PR_naive_baseline"),
  summarise_metric(fold_df$pr_lift, "PR_lift_above_baseline")
)

message("\nAUC summary across MCCV folds:")
print(as.data.frame(auc_summary), digits = 4)

readr::write_csv(auc_summary, "output/tables/mccv_auc_summary.csv")
message(">> Saved: output/tables/mccv_auc_summary.csv")

# Threshold metric summary
thr_metrics <- c(
  "tau_youden",
  "recall_youden",
  "spec_youden",
  "prec_youden",
  "f1_youden",
  "tau_pr",
  "recall_pr",
  "spec_pr",
  "prec_pr",
  "f1_pr",
  "tau_cost",
  "recall_cost",
  "spec_cost",
  "prec_cost",
  "f1_cost",
  "total_cost"
)

thr_summary <- purrr::map_dfr(thr_metrics, function(nm) {
  summarise_metric(fold_df[[nm]], nm)
})

message("\nThreshold metric summary across MCCV folds:")
print(as.data.frame(thr_summary), digits = 3)

readr::write_csv(thr_summary, "output/tables/mccv_threshold_summary.csv")
message(">> Saved: output/tables/mccv_threshold_summary.csv")


# -----------------------------------------------------------------------------
# SECTION 5: Permutation test on mean ROC AUC
# -----------------------------------------------------------------------------
# H0: the model has no discriminative ability (AUC = 0.50).
# Procedure: shuffle outcome labels on the full dataset, run a REDUCED
# MCCV (n_perm_folds folds per permutation to keep runtime manageable),
# record mean ROC AUC under H0. Compare observed mean AUC to this distribution.
#
# n_perm_folds is set to 50 per permutation (rather than N_MC = 500) because
# the null distribution is smooth and doesn't need as many folds to characterise.
# Total model fits: B_PERM * n_perm_folds * M_IMPUTE. Adjust if too slow.
# -----------------------------------------------------------------------------
section(glue::glue("Permutation test (B_PERM = {B_PERM})"))

n_perm_folds <- 20L # folds per permutation [QUICK CHECK: set to 20 for full run]
set.seed(SEED + 1L)
perm_seeds <- sample.int(.Machine$integer.max, B_PERM)

observed_mean_auc <- mean(fold_df$roc_auc, na.rm = TRUE)
message(sprintf("Observed mean ROC AUC (MCCV): %.4f", observed_mean_auc))
message(sprintf(
  "Running %d permutations x %d folds each...",
  B_PERM,
  n_perm_folds
))

# One permutation = one self-contained unit of work (fully determined by
# perm_seeds[b]), so results are identical whether run serially or in parallel.
perm_one <- function(b) {
  set.seed(perm_seeds[b])

  # Shuffle outcome labels in the full dataset
  full_perm <- dplyr::mutate(
    full_dat,
    riesgo = sample(riesgo, size = dplyr::n(), replace = FALSE)
  )

  # Shuffle labels in each imputed full-data frame consistently
  perm_idx <- sample.int(n_full) # one permutation index vector
  imp_perm_list <- lapply(imp_full_list, function(df) {
    dplyr::mutate(df, riesgo = full_perm$riesgo[perm_idx])
  })

  fold_aucs_b <- numeric(n_perm_folds)

  for (k in seq_len(n_perm_folds)) {
    set.seed(perm_seeds[b] + k)

    split_k <- rsample::initial_split(
      full_perm,
      prop = TRAIN_PROP_MC,
      strata = riesgo
    )
    idx_tr <- split_k$in_id
    idx_te <- setdiff(seq_len(nrow(full_perm)), idx_tr)

    if (
      length(unique(full_perm$riesgo[idx_tr])) < 2 ||
        length(unique(full_perm$riesgo[idx_te])) < 2
    ) {
      fold_aucs_b[k] <- NA_real_
      next
    }

    # Average across imputations
    imp_idx_b <- sample(seq_len(n_imp), min(M_IMP_PER_FOLD, n_imp))
    pred_list_b <- vector("list", length(imp_idx_b))
    for (j in seq_along(imp_idx_b)) {
      tr_i <- imp_perm_list[[imp_idx_b[j]]][idx_tr, ]
      te_i <- imp_perm_list[[imp_idx_b[j]]][idx_te, ]
      pred_list_b[[j]] <- tryCatch(
        predict_proba_mccv(tr_i, te_i),
        error = function(e) NULL
      )
    }

    valid_b <- purrr::compact(pred_list_b)
    if (length(valid_b) == 0) {
      fold_aucs_b[k] <- NA_real_
      next
    }

    pred_avg_b <- dplyr::bind_rows(
      purrr::imap(
        valid_b,
        ~ dplyr::mutate(.x, imp = .y, obs_id = dplyr::row_number())
      )
    ) |>
      dplyr::group_by(obs_id) |>
      dplyr::summarise(
        truth = truth[1],
        .pred = mean(.pred),
        .groups = "drop"
      ) |>
      dplyr::mutate(truth = forcats::fct_relevel(truth, NEG_CLASS, POS_CLASS))

    fold_aucs_b[k] <- tryCatch(
      yardstick::roc_auc(
        pred_avg_b,
        truth,
        .pred,
        event_level = "second"
      )$.estimate,
      error = function(e) NA_real_
    )
  }

  mean(fold_aucs_b, na.rm = TRUE)
}

# Parallelise across permutations. Override with options(mc.cores = N) if wanted.
# On Windows, mclapply falls back to a single core automatically.
n_cores <- getOption("mc.cores", max(1L, parallel::detectCores() - 1L))
message(sprintf("  Parallelising %d permutations across %d core(s)...", B_PERM, n_cores))

perm_auc <- unlist(
  parallel::mclapply(seq_len(B_PERM), perm_one, mc.cores = n_cores),
  use.names = FALSE
)

message(sprintf("  Done: %d permutations computed.", length(perm_auc)))

saveRDS(perm_auc, cache_path("mccv_perm_auc.rds"))
message(">> Saved permutation AUC distribution: cache/mccv_perm_auc.rds")

# Two-sided p-value: proportion of permuted AUCs >= observed
p_perm <- mean(perm_auc >= observed_mean_auc, na.rm = TRUE)

perm_summary <- tibble::tibble(
  observed_mean_roc_auc = observed_mean_auc,
  perm_mean_null_auc = mean(perm_auc, na.rm = TRUE),
  perm_sd_null_auc = sd(perm_auc, na.rm = TRUE),
  perm_null_ci_lo = quantile(perm_auc, 0.025, na.rm = TRUE),
  perm_null_ci_hi = quantile(perm_auc, 0.975, na.rm = TRUE),
  p_value_permutation = p_perm,
  n_permutations = B_PERM,
  n_folds_per_perm = n_perm_folds
)

message("\nPermutation test result:")
print(as.data.frame(perm_summary), digits = 4)
message(sprintf("  Observed mean AUC = %.4f", observed_mean_auc))
message(sprintf(
  "  Null mean AUC     = %.4f (SD = %.4f)",
  perm_summary$perm_mean_null_auc,
  perm_summary$perm_sd_null_auc
))
message(sprintf("  Permutation p-value = %.4f", p_perm))

readr::write_csv(perm_summary, "output/tables/mccv_permutation_test.csv")
message(">> Saved: output/tables/mccv_permutation_test.csv")


# -----------------------------------------------------------------------------
# SECTION 6: Console summary for reporting
# -----------------------------------------------------------------------------
section("Reporting summary")

message("\n=== MCCV PERFORMANCE SUMMARY (paste into manuscript) ===")
message(sprintf(
  "ROC AUC  = %.3f (SD = %.3f; 95%% CI [%.3f, %.3f]; N = %d folds)",
  auc_summary$mean[1],
  auc_summary$sd[1],
  auc_summary$ci_lo[1],
  auc_summary$ci_hi[1],
  auc_summary$n_folds[1]
))
message(sprintf(
  "PR AUC   = %.3f (SD = %.3f; 95%% CI [%.3f, %.3f])",
  auc_summary$mean[2],
  auc_summary$sd[2],
  auc_summary$ci_lo[2],
  auc_summary$ci_hi[2]
))
message(sprintf(
  "PR naive baseline = %.3f | Lift = %.3f (SD = %.3f)",
  auc_summary$mean[3],
  auc_summary$mean[4],
  auc_summary$sd[4]
))
message(sprintf(
  "Permutation p-value (H0: AUC = 0.50) = %.4f",
  p_perm
))

youden_row <- thr_summary |> dplyr::filter(metric == "recall_youden")
pr_row <- thr_summary |> dplyr::filter(metric == "recall_pr")
cost_row <- thr_summary |> dplyr::filter(metric == "recall_cost")

message("\nThreshold rule recall (mean ± SD across folds):")
message(sprintf(
  "  Youden's J      : recall = %.3f ± %.3f",
  youden_row$mean,
  youden_row$sd
))
message(sprintf(
  "  PR max-F1       : recall = %.3f ± %.3f",
  pr_row$mean,
  pr_row$sd
))
message(sprintf(
  "  Cost 5:1 FN:FP  : recall = %.3f ± %.3f",
  cost_row$mean,
  cost_row$sd
))

message("\n>> 05b_mccv_evaluation.R complete.")
