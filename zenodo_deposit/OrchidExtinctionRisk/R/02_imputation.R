# =============================================================================
# 02_imputation.R
# =============================================================================
# PURPOSE: Apply Multiple Imputation by Chained Equations (MICE) separately
#          to the training and test sets to handle missing CV values.
#
# WHY MULTIPLE IMPUTATION?
#   Many species have CVs missing for one or more traits because some source
#   books report only a single measurement. Complete-case analysis would lose
#   too many species and create biased estimates. MICE generates m = 30 plausible
#   complete datasets, propagating missingness uncertainty through the analysis.
#
# KEY DESIGN DECISIONS:
#   - Train and test are imputed SEPARATELY to prevent data leakage
#   - Outcome (riesgo) is EXCLUDED from the imputation model
#   - Imputed CVs are forced to >= 0 (biologically impossible to have negative CV)
#   - Imputations are PAIRED: imputation i of train always used with imputation i
#     of test (avoids an m_train x m_test = 900 prediction explosion)
#
# INPUTS:  cache/train.rds, cache/test.rds, cache/all_preds.rds
# OUTPUTS: cache/imp_train.rds, cache/imp_test.rds
# =============================================================================

source("R/00_config.R")


# -----------------------------------------------------------------------------
# STEP 1: Load preprocessed data
# -----------------------------------------------------------------------------
message("\n===== 02_imputation.R =====")

train     <- cache_read("train.rds")
test      <- cache_read("test.rds")
all_preds <- cache_read("all_preds.rds")

stopifnot(!is.null(train), !is.null(test), !is.null(all_preds))


# -----------------------------------------------------------------------------
# STEP 2: Define the imputation helper
# -----------------------------------------------------------------------------
# impute_block() takes a data frame and returns a mice 'mids' object.
# It:
#   (a) Uses quickpred() to build a sensible predictor matrix automatically,
#       excluding the outcome column entirely
#   (b) Sets PMM (predictive mean matching) for all numeric CV columns
#   (c) Enforces CV >= 0 via MICE's post-processing hook

impute_block <- function(dat, m, outcome = "riesgo") {
  stopifnot(outcome %in% names(dat))

  # (a) Automatic predictor matrix: minpuc=0.25 means a variable is only used
  #     as a predictor in the imputation model if it has data for >=25% of rows
  predM <- mice::quickpred(dat, exclude = outcome, minpuc = 0.25)

  # Completely zero out the outcome row and column (double-safety against leakage)
  predM[outcome, ] <- 0
  predM[, outcome] <- 0

  # (b) Set imputation method: PMM for all numeric columns, "" for the outcome
  method_vec <- mice::make.method(dat)
  num_cols   <- names(dat)[vapply(dat, is.numeric, logical(1))]
  method_vec[num_cols]  <- IMPUTE_METHOD
  method_vec[outcome]   <- ""         # outcome is not imputed

  # (c) Post-processing: floor imputed CV values at 0
  post_vec <- mice::make.post(dat)
  cv_cols  <- grep("^Cv_un_", names(dat), value = TRUE)
  for (v in cv_cols) {
    if (method_vec[v] != "") {
      post_vec[v] <- "imp[[j]][,i] <- pmax(imp[[j]][,i], 0)"
    }
  }

  mice::mice(
    dat,
    m               = m,
    maxit           = MAXIT_MICE,
    method          = method_vec,
    predictorMatrix = predM,
    post            = post_vec,
    seed            = SEED,
    printFlag       = FALSE   # suppress iteration output (see convergence plots in 07_figures.R)
  )
}


# -----------------------------------------------------------------------------
# STEP 3: Impute training set (cached)
# -----------------------------------------------------------------------------
# If cache/imp_train.rds already exists, it is loaded instead of recomputing.
# Delete cache/imp_train.rds to force re-imputation.

imp_train <- cache_read("imp_train.rds")

if (is.null(imp_train)) {
  message(">> Imputing TRAIN set (m = ", M_IMPUTE, ", maxit = ", MAXIT_MICE, ")...")
  message("   This may take a few minutes.")

  mi_data_train <- train |> dplyr::select(riesgo, dplyr::all_of(all_preds))
  imp_train     <- impute_block(mi_data_train, m = M_IMPUTE)

  cache_write(imp_train, "imp_train.rds")
} else {
  message(">> TRAIN imputation loaded from cache (m = ", imp_train$m, ")")
}


# -----------------------------------------------------------------------------
# STEP 4: Impute test set (cached)
# -----------------------------------------------------------------------------
# Test set is imputed using its own internal correlations -- NOT informed by
# training data. This is the correct approach for an honest out-of-sample test.

imp_test <- cache_read("imp_test.rds")

if (is.null(imp_test)) {
  message(">> Imputing TEST set (m = ", M_IMPUTE, ", maxit = ", MAXIT_MICE, ")...")

  mi_data_test <- test |> dplyr::select(riesgo, dplyr::all_of(all_preds))
  imp_test     <- impute_block(mi_data_test, m = M_IMPUTE)

  cache_write(imp_test, "imp_test.rds")
} else {
  message(">> TEST imputation loaded from cache (m = ", imp_test$m, ")")
}


# -----------------------------------------------------------------------------
# STEP 5: Verify pairing
# -----------------------------------------------------------------------------
# Both objects must have the same m so they can be paired (imp i <-> imp i).

stopifnot(imp_train$m == imp_test$m)
message(">> Imputation pairing confirmed: m_train = m_test = ", imp_train$m)


# -----------------------------------------------------------------------------
# STEP 6: Quick convergence check (printed, not plotted -- see 07_figures.R)
# -----------------------------------------------------------------------------
# The mean of imputed values should stabilize across MICE iterations.
# Large trends indicate the chain has not converged -- increase MAXIT_MICE.

message(">> MICE convergence summary (mean of imputed values, last 3 iterations):")
for (v in grep("^Cv_un_", names(imp_train$data), value = TRUE)) {
  chain_means <- imp_train$chainMean[v, , ]   # iterations x imputations
  if (all(is.finite(chain_means))) {
    last3 <- chain_means[max(1, nrow(chain_means)-2):nrow(chain_means), ]
    message(sprintf("  %-25s last-3 iter range: [%.3f, %.3f]",
                    v, min(last3), max(last3)))
  }
}

message("\n>> 02_imputation.R complete.")
