# =============================================================================
# 03_model_selection.R
# =============================================================================
# PURPOSE: Fit class-weighted logistic regression for every possible non-empty
#          subset of the CV predictors, score each subset with AIC / AICc / BIC
#          (averaged across imputations), and rank them.
#
# WHY ALL-SUBSETS?
#   With only 7 predictors there are 127 possible non-empty subsets -- a small
#   enough number to evaluate exhaustively. This avoids stepwise selection bias
#   and is consistent with an information-theoretic multimodel inference approach.
#
# WHY CLASS WEIGHTS?
#   The dataset is imbalanced (~70% Threatened). Without weights, logistic
#   regression maximises likelihood by over-predicting the majority class.
#   Inverse-frequency weights give each class equal influence on the log-likelihood.
#
# SCORING STRATEGY:
#   For each subset x each imputed dataset, we fit one model and record AIC/AICc/BIC.
#   We then AVERAGE the information criterion across imputations to get a single
#   representative score per subset. This is the recommended approach for MI
#   (Burnham & Anderson 2002 extended to multiply-imputed data).
#
# INPUTS:  cache/imp_train.rds, cache/all_preds.rds
# OUTPUTS: cache/model_results_all.csv          -- all subsets, all scores
#          cache/model_results_BIC.csv           -- ranked by BIC
#          cache/model_selection_BIC_top4.csv    -- Delta-BIC <= 4 set
#          cache/bic_variable_inclusion_full.csv -- weighted inclusion per trait
#          cache/bic_variable_inclusion_top4.csv
#          cache/best_features.txt               -- best model features (-> 04)
#          output/tables/BIC_model_table.csv     -- copy for 04_inference.R
# =============================================================================

source("R/00_config.R")


# -----------------------------------------------------------------------------
# STEP 1: Clear model-selection cache, then load imputed data
# -----------------------------------------------------------------------------
message("\n===== 03_model_selection.R =====")

MODEL_CACHE_FILES <- c(
  "model_results.rds",
  "model_results_all.csv",
  "model_results_BIC.csv",
  "model_selection_BIC_top4.csv",
  "bic_variable_inclusion_full.csv",
  "bic_variable_inclusion_top4.csv",
  "best_features.txt"           # cleared here, written fresh in Step 6b
)

cleared <- character(0)
for (f in MODEL_CACHE_FILES) {
  p <- cache_path(f)
  if (file.exists(p)) {
    file.remove(p)
    cleared <- c(cleared, f)
  }
}
if (length(cleared) > 0) {
  message(">> Cache cleared: ", paste(cleared, collapse = ", "))
} else {
  message(">> No model cache files found to clear (first run).")
}

imp_train <- cache_read("imp_train.rds")
all_preds <- cache_read("all_preds.rds")
stopifnot(!is.null(imp_train), !is.null(all_preds))

IMP_TRAIN_PATH <- cache_path("imp_train.rds")


# -----------------------------------------------------------------------------
# STEP 2: Class-weight factory
# -----------------------------------------------------------------------------
make_weights_factory <- function(train_df) {
  N <- nrow(train_df)
  C <- nlevels(train_df$riesgo)
  w_map <- train_df |>
    dplyr::count(riesgo) |>
    dplyr::mutate(w = N / (C * n)) |>
    dplyr::select(riesgo, w)

  function(y_factor) {
    w <- dplyr::left_join(
      tibble::tibble(riesgo = y_factor),
      w_map,
      by = "riesgo"
    )$w
    w[!is.finite(w)] <- mean(w, na.rm = TRUE)
    w
  }
}

train_for_weights <- mice::complete(imp_train, action = 1) |>
  dplyr::mutate(riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS))

make_weights <- make_weights_factory(train_for_weights)


# -----------------------------------------------------------------------------
# STEP 3: Enumerate all non-empty predictor subsets
# -----------------------------------------------------------------------------
p <- length(all_preds)
subsets <- unlist(
  lapply(seq_len(p), \(k) combn(all_preds, k, simplify = FALSE)),
  recursive = FALSE
)
message(">> ", p, " predictors -> ", length(subsets), " non-empty subsets to score")


# -----------------------------------------------------------------------------
# STEP 4: Per-subset scoring function
# -----------------------------------------------------------------------------
ic_for_subset <- function(
  s,
  NEG_CLASS,
  POS_CLASS,
  CORR_THRESH,
  make_weights,
  imp_path
) {
  imp_tr <- readRDS(imp_path)

  aics  <- numeric(imp_tr$m)
  aiccs <- numeric(imp_tr$m)
  bics  <- numeric(imp_tr$m)

  for (i in seq_len(imp_tr$m)) {
    comp_i <- mice::complete(imp_tr, action = i) |>
      dplyr::select(riesgo, dplyr::all_of(s)) |>
      dplyr::mutate(riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS))

    rec_corr <- recipes::recipe(riesgo ~ ., data = comp_i) |>
      recipes::step_zv() |>
      recipes::step_corr(
        recipes::all_numeric_predictors(),
        threshold = CORR_THRESH
      )
    di <- recipes::bake(recipes::prep(rec_corr), new_data = comp_i)

    if (ncol(di) <= 1L) {
      rec_zv <- recipes::recipe(riesgo ~ ., data = comp_i) |> recipes::step_zv()
      di <- recipes::bake(recipes::prep(rec_zv), new_data = comp_i)
    }
    if (ncol(di) <= 1L) {
      aics[i] <- aiccs[i] <- bics[i] <- NA_real_
      next
    }

    w_i <- make_weights(di$riesgo)
    fit_i <- try(
      suppressWarnings(
        stats::glm(riesgo ~ ., data = di, family = stats::binomial(), weights = w_i)
      ),
      silent = TRUE
    )
    if (inherits(fit_i, "try-error")) {
      aics[i] <- aiccs[i] <- bics[i] <- NA_real_
      next
    }

    ll_val  <- try(stats::logLik(fit_i), silent = TRUE)
    aic_val <- try(stats::AIC(fit_i),    silent = TRUE)
    if (inherits(ll_val, "try-error") || inherits(aic_val, "try-error")) {
      aics[i] <- aiccs[i] <- bics[i] <- NA_real_
      next
    }

    k_params <- attr(ll_val, "df")
    n_i      <- nrow(di)
    ll_num   <- as.numeric(ll_val)
    aic_num  <- as.numeric(aic_val)

    aicc_i <- if ((n_i - k_params - 1) > 0) {
      aic_num + (2 * k_params * (k_params + 1)) / (n_i - k_params - 1)
    } else {
      NA_real_
    }

    bic_i <- -2 * ll_num + k_params * log(n_i)

    aics[i]  <- aic_num
    aiccs[i] <- aicc_i
    bics[i]  <- bic_i
  }

  tibble::tibble(
    features     = list(s),
    k_predictors = length(s),
    AIC_mean     = mean(aics,  na.rm = TRUE),
    AICc_mean    = mean(aiccs, na.rm = TRUE),
    BIC_mean     = mean(bics,  na.rm = TRUE),
    AIC_n_ok     = sum(is.finite(aics)),
    AICc_n_ok    = sum(is.finite(aiccs)),
    BIC_n_ok     = sum(is.finite(bics))
  )
}

ic_safe <- function(s, ...) {
  tryCatch(
    ic_for_subset(s, ...),
    error = \(e) tibble::tibble(
      features     = list(s),
      k_predictors = length(s),
      AIC_mean     = NA_real_,
      AICc_mean    = NA_real_,
      BIC_mean     = NA_real_,
      AIC_n_ok     = 0L,
      AICc_n_ok    = 0L,
      BIC_n_ok     = 0L
    )
  )
}


# -----------------------------------------------------------------------------
# STEP 5: Score all subsets (parallel, with sequential fallback)
# -----------------------------------------------------------------------------
mi_results <- cache_read("model_results.rds")

if (is.null(mi_results)) {
  message(">> Scoring ", length(subsets), " subsets across m = ", imp_train$m, " imputations...")
  message("   Using ", if (PARALLEL) paste(N_WORKERS, "parallel workers") else "sequential mode")

  old_plan <- future::plan()
  on.exit(future::plan(old_plan), add = TRUE)

  if (PARALLEL) {
    future::plan(future::multisession, workers = N_WORKERS)
    old_gmax <- getOption("future.globals.maxSize")
    on.exit(options(future.globals.maxSize = old_gmax), add = TRUE)
    options(future.globals.maxSize = 2 * 1024^3)
  }

  opts <- furrr::furrr_options(seed = SEED, globals = TRUE, scheduling = 1)

  run_parallel <- function() {
    furrr::future_map_dfr(
      subsets, ic_safe,
      NEG_CLASS    = NEG_CLASS,
      POS_CLASS    = POS_CLASS,
      CORR_THRESH  = CORR_THRESH,
      make_weights = make_weights,
      imp_path     = IMP_TRAIN_PATH,
      .options     = opts
    )
  }

  run_sequential <- function() {
    future::plan(future::sequential)
    purrr::map_dfr(
      subsets, ic_safe,
      NEG_CLASS    = NEG_CLASS,
      POS_CLASS    = POS_CLASS,
      CORR_THRESH  = CORR_THRESH,
      make_weights = make_weights,
      imp_path     = IMP_TRAIN_PATH
    )
  }

  mi_results_raw <- tryCatch(
    run_parallel(),
    error = \(e) {
      message("!! Parallel failed: ", conditionMessage(e), " -- retrying sequentially")
      run_sequential()
    }
  )

  n_ok <- sum(is.finite(mi_results_raw$BIC_mean))
  message(">> Subsets with valid BIC: ", n_ok, " / ", nrow(mi_results_raw))
  if (n_ok == 0L) {
    stop(
      "All BIC scores are NA. Likely cause: make_weights or imp_path not ",
      "reaching workers. Try setting PARALLEL = FALSE in 00_config.R to debug."
    )
  }

  cache_write(mi_results_raw, "model_results.rds")

  flatten_features <- function(df) {
    df |> dplyr::mutate(
      features = vapply(features, \(s) paste(s, collapse = " + "), character(1))
    )
  }
  readr::write_csv(flatten_features(mi_results_raw), cache_path("model_results_all.csv"))

  mi_results <- mi_results_raw
}


# -----------------------------------------------------------------------------
# STEP 6: Rank by BIC and build Delta-BIC <= 4 model set
# -----------------------------------------------------------------------------
features_to_string <- \(xs) paste(trimws(xs), collapse = " + ")

bic_tab <- mi_results |>
  dplyr::mutate(
    features_str = purrr::map_chr(features, features_to_string),
    delta_BIC    = BIC_mean - min(BIC_mean, na.rm = TRUE),
    rel_w        = exp(-0.5 * delta_BIC),
    wBIC         = rel_w / sum(rel_w, na.rm = TRUE)
  ) |>
  dplyr::arrange(delta_BIC) |>
  dplyr::transmute(
    rank         = dplyr::row_number(),
    k_predictors,
    features     = features_str,
    AIC_mean     = round(AIC_mean,  4),
    AICc_mean    = round(AICc_mean, 4),
    BIC_mean     = round(BIC_mean,  4),
    delta_BIC    = round(delta_BIC, 4),
    wBIC         = signif(wBIC, 6),
    AIC_n_ok,
    AICc_n_ok,
    BIC_n_ok
  )

readr::write_csv(bic_tab, cache_path("model_results_BIC.csv"))

bic_top <- bic_tab |>
  dplyr::filter(delta_BIC <= DELTA_THRESHOLD) |>
  dplyr::mutate(wBIC_norm = wBIC / sum(wBIC))

readr::write_csv(bic_top, cache_path("model_selection_BIC_top4.csv"))

message("\n>> Best model by BIC:")
print(dplyr::slice(bic_tab, 1))
message(">> Delta-BIC <= ", DELTA_THRESHOLD, " set: ", nrow(bic_top), " models")
message(">> Cumulative BIC weight in top set: ", round(sum(bic_top$wBIC), 4))


# -----------------------------------------------------------------------------
# STEP 6b: Bridge fix -- write outputs required by 04_inference.R
# -----------------------------------------------------------------------------
# 04_inference.R expects:
#   cache/best_features.txt        -- one feature name per line (best BIC model)
#   output/tables/BIC_model_table.csv -- full BIC-ranked table
#
# Previously this had to be done manually between scripts. It is now permanent.

best_features <- unlist(strsplit(bic_tab$features[1], " \\+ "))
writeLines(best_features, cache_path("best_features.txt"))
message("\n>> Best features written to cache/best_features.txt: ",
        paste(best_features, collapse = ", "))

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
readr::write_csv(bic_tab, "output/tables/BIC_model_table.csv")
message(">> BIC model table written to output/tables/BIC_model_table.csv")


# -----------------------------------------------------------------------------
# STEP 7: Variable inclusion probabilities
# -----------------------------------------------------------------------------
has_var  <- function(feat_str, v) grepl(paste0("\\b", v, "\\b"), feat_str)
var_names <- sort(unique(unlist(strsplit(bic_tab$features, " \\+ "))))

incl_full <- purrr::map_dfr(var_names, \(v) tibble::tibble(
  variable       = v,
  inclusion_wBIC = sum(bic_tab$wBIC[has_var(bic_tab$features, v)], na.rm = TRUE)
)) |> dplyr::arrange(dplyr::desc(inclusion_wBIC))

incl_top <- purrr::map_dfr(var_names, \(v) tibble::tibble(
  variable       = v,
  inclusion_wBIC = sum(bic_top$wBIC[has_var(bic_top$features, v)], na.rm = TRUE)
)) |> dplyr::arrange(dplyr::desc(inclusion_wBIC))

readr::write_csv(incl_full, cache_path("bic_variable_inclusion_full.csv"))
readr::write_csv(incl_top,  cache_path("bic_variable_inclusion_top4.csv"))

message("\n>> Variable inclusion (full BIC table):")
print(incl_full, n = nrow(incl_full))

message("\n>> Variable inclusion (Delta-BIC <= 2 set):")
print(incl_top, n = nrow(incl_top))

message("\n>> 03_model_selection.R complete.")
