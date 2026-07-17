# =============================================================================
# 10_phylo_model_selection.R
# =============================================================================
# PURPOSE (2026 revision -- addresses Handling Editor + Reviewer 2):
#   Repeat the FULL 127-model complete-subset BIC selection (as in
#   03_model_selection.R) but using PHYLOGENETIC logistic regression
#   (phylolm::phyloglm) so that non-independence among related species is
#   modelled. If the top model set and the sign/inclusion pattern are preserved,
#   the CV-risk associations are robust to phylogenetic structure.
#
# RELATIONSHIP TO 03:
#   03  : stats::glm, class-weighted, information criterion averaged over m imputations.
#   10  : phylolm::phyloglm (logistic_MPLE), phylogenetic covariance, BIC averaged
#         over m imputations. Same subset enumeration, same corr-drop, same pooling.
#
# NOTE ON CLASS WEIGHTS:
#   phyloglm does not support case weights. The primary phylogenetic fit is
#   therefore UNWEIGHTED. Class-weighting (as in the original models) is retained
#   in the taxonomic-mixed-model robustness check, 11_glmm_robustness.R. Reporting
#   both brackets the two concerns (imbalance handling + phylogenetic correction).
#
# INPUTS : cache/imp_train.rds, cache/train.rds, cache/all_preds.rds,
#          cache/phylo_tree_otl.rds  (from 09_phylogeny.R)
# OUTPUTS: cache/phylo_model_results.rds
#          cache/phylo_model_results_BIC.csv
#          cache/phylo_model_selection_BIC_top.csv
#          cache/phylo_variable_inclusion_full.csv
#          output/tables/phylo_vs_nonphylo_topset.csv  -- side-by-side comparison
# =============================================================================

source("R/00_config.R")
if (!requireNamespace("phylolm", quietly = TRUE)) {
  stop("Install 'phylolm' (install.packages('phylolm')).")
}
library(ape)

section("10_phylo_model_selection.R -- phylogenetic all-subsets BIC selection")

# Which tree to use as PRIMARY. Switch to "phylo_tree_taxo.rds" for the taxonomy
# sensitivity run.
TREE_FILE <- "phylo_tree_otl.rds"
M_PHYLO <- M_IMPUTE # imputations to use; lower (e.g. 25) to speed up testing
PHYLO_METHOD <- "logistic_MPLE"

# Cache filename encodes M_PHYLO so an m=10 smoke test and an m=100 run never
# collide. To force a fresh score, delete the matching cache/phylo_model_results_m*.rds
RESULTS_CACHE <- paste0("phylo_model_results_m", M_PHYLO, ".rds")

# -----------------------------------------------------------------------------
# STEP 1: Load imputations, predictors, tree, and the species labels for train
# -----------------------------------------------------------------------------
imp_train <- cache_read("imp_train.rds")
all_preds <- cache_read("all_preds.rds")
train <- cache_read("train.rds") # patched 01 -> carries `species`
tree0 <- cache_read(TREE_FILE)
stopifnot(
  !is.null(imp_train),
  !is.null(all_preds),
  !is.null(train),
  !is.null(tree0)
)
stopifnot("species" %in% names(train))

# mice::complete() preserves row order, so train$species aligns row-for-row with
# each completed imputation of imp_train.
sp_train <- train$species
stopifnot(length(sp_train) == nrow(imp_train$data))

# Fixed analyzable set: train species that are present as tips in the tree.
# Using ONE fixed set for every subset/imputation keeps BIC comparable (same n).
in_tree <- sp_train %in% tree0$tip.label
n_dropped <- sum(!in_tree)
analy_species <- sp_train[in_tree]
tree <- ape::drop.tip(tree0, setdiff(tree0$tip.label, analy_species))
message(
  ">> Train species: ",
  length(sp_train),
  " | on tree: ",
  length(analy_species),
  " | dropped (not on tree): ",
  n_dropped
)
if (n_dropped > 0) {
  message("   Dropped: ", paste(sp_train[!in_tree], collapse = ", "))
}

IMP_TRAIN_PATH <- cache_path("imp_train.rds")
TREE_PATH <- cache_path(TREE_FILE)

# -----------------------------------------------------------------------------
# STEP 2: Enumerate all non-empty predictor subsets (identical to 03)
# -----------------------------------------------------------------------------
p <- length(all_preds)
subsets <- unlist(
  lapply(seq_len(p), \(k) combn(all_preds, k, simplify = FALSE)),
  recursive = FALSE
)
message(">> ", p, " predictors -> ", length(subsets), " non-empty subsets")

# -----------------------------------------------------------------------------
# STEP 3: Per-subset phylogenetic scoring (BIC averaged over imputations)
# -----------------------------------------------------------------------------
phylo_ic_for_subset <- function(
  s,
  imp_path,
  tree_path,
  sp_train,
  in_tree,
  NEG_CLASS,
  POS_CLASS,
  CORR_THRESH,
  M_PHYLO,
  PHYLO_METHOD
) {
  imp_tr <- readRDS(imp_path)
  tree <- readRDS(tree_path)
  m_use <- min(M_PHYLO, imp_tr$m)
  bics <- rep(NA_real_, m_use)

  for (i in seq_len(m_use)) {
    comp_i <- mice::complete(imp_tr, action = i)
    comp_i$species <- sp_train # row-aligned
    comp_i <- comp_i[in_tree, , drop = FALSE] # keep species on tree

    # Drop within-subset collinear predictors (|r| >= CORR_THRESH), mirroring 03
    X <- comp_i[, s, drop = FALSE]
    if (length(s) > 1) {
      cormat <- suppressWarnings(stats::cor(X))
      drop <- character(0)
      for (a in seq_len(ncol(cormat) - 1)) {
        for (b in (a + 1):ncol(cormat)) {
          if (is.finite(cormat[a, b]) && abs(cormat[a, b]) >= CORR_THRESH) {
            drop <- union(drop, colnames(cormat)[b])
          }
        }
      }
      keep <- setdiff(s, drop)
    } else {
      keep <- s
    }
    if (length(keep) == 0) {
      next
    }

    dfit <- data.frame(
      risk01 = as.integer(
        factor(comp_i$riesgo, levels = c(NEG_CLASS, POS_CLASS)) == POS_CLASS
      ),
      comp_i[, keep, drop = FALSE]
    )
    rownames(dfit) <- comp_i$species
    tr_i <- ape::drop.tip(tree, setdiff(tree$tip.label, rownames(dfit)))
    dfit <- dfit[tr_i$tip.label, , drop = FALSE]

    frm <- stats::as.formula(paste("risk01 ~", paste(keep, collapse = " + ")))
    fit <- try(
      suppressWarnings(
        phylolm::phyloglm(
          frm,
          data = dfit,
          phy = tr_i,
          method = PHYLO_METHOD,
          btol = 20
        )
      ),
      silent = TRUE
    )
    if (inherits(fit, "try-error")) {
      next
    }

    ll <- try(as.numeric(logLik(fit)), silent = TRUE)
    if (inherits(ll, "try-error") || !is.finite(ll)) {
      next
    }
    k_par <- length(stats::coef(fit)) + 1L # regression coefs + alpha
    n_i <- nrow(dfit)
    bics[i] <- -2 * ll + k_par * log(n_i)
  }

  tibble::tibble(
    features = list(s),
    k_predictors = length(s),
    BIC_mean = mean(bics, na.rm = TRUE),
    BIC_n_ok = sum(is.finite(bics))
  )
}

phylo_ic_safe <- function(s, ...) {
  tryCatch(phylo_ic_for_subset(s, ...), error = \(e) {
    tibble::tibble(
      features = list(s),
      k_predictors = length(s),
      BIC_mean = NA_real_,
      BIC_n_ok = 0L
    )
  })
}

# -----------------------------------------------------------------------------
# STEP 4: Score all subsets (parallel with sequential fallback, as in 03)
# -----------------------------------------------------------------------------
res <- cache_read(RESULTS_CACHE)
if (is.null(res)) {
  message(
    ">> Scoring ",
    length(subsets),
    " subsets x m = ",
    M_PHYLO,
    " with phyloglm. This is slower than 03; be patient."
  )
  old_plan <- future::plan()
  on.exit(future::plan(old_plan), add = TRUE)
  args <- list(
    imp_path = IMP_TRAIN_PATH,
    tree_path = TREE_PATH,
    sp_train = sp_train,
    in_tree = in_tree,
    NEG_CLASS = NEG_CLASS,
    POS_CLASS = POS_CLASS,
    CORR_THRESH = CORR_THRESH,
    M_PHYLO = M_PHYLO,
    PHYLO_METHOD = PHYLO_METHOD
  )

  run <- function() {
    if (PARALLEL) {
      future::plan(future::multisession, workers = N_WORKERS)
      options(future.globals.maxSize = 2 * 1024^3)
    }
    furrr::future_map_dfr(
      subsets,
      \(s) do.call(phylo_ic_safe, c(list(s), args)),
      .options = furrr::furrr_options(seed = SEED)
    )
  }
  res <- tryCatch(run(), error = \(e) {
    message("!! Parallel failed (", conditionMessage(e), ") -- sequential.")
    future::plan(future::sequential)
    purrr::map_dfr(subsets, \(s) do.call(phylo_ic_safe, c(list(s), args)))
  })
  message(
    ">> Subsets with valid BIC: ",
    sum(is.finite(res$BIC_mean)),
    " / ",
    nrow(res)
  )
  cache_write(res, RESULTS_CACHE)
}

# -----------------------------------------------------------------------------
# STEP 5: Rank, delta-BIC set, weights, variable inclusion (mirror 03)
# -----------------------------------------------------------------------------
fstr <- \(xs) paste(trimws(xs), collapse = " + ")
bic_tab <- res |>
  dplyr::mutate(
    features = purrr::map_chr(features, fstr),
    delta_BIC = BIC_mean - min(BIC_mean, na.rm = TRUE),
    rel_w = exp(-0.5 * delta_BIC),
    wBIC = rel_w / sum(rel_w, na.rm = TRUE)
  ) |>
  dplyr::arrange(delta_BIC) |>
  dplyr::mutate(rank = dplyr::row_number()) |>
  dplyr::select(
    rank,
    k_predictors,
    features,
    BIC_mean,
    delta_BIC,
    wBIC,
    BIC_n_ok
  )
readr::write_csv(bic_tab, cache_path("phylo_model_results_BIC.csv"))

bic_top <- dplyr::filter(bic_tab, delta_BIC <= DELTA_THRESHOLD)
readr::write_csv(bic_top, cache_path("phylo_model_selection_BIC_top.csv"))

has_var <- \(fs, v) grepl(paste0("\\b", v, "\\b"), fs)
var_names <- sort(unique(unlist(strsplit(bic_tab$features, " \\+ "))))
incl_full <- purrr::map_dfr(var_names, \(v) {
  tibble::tibble(
    variable = v,
    inclusion_wBIC = sum(
      bic_tab$wBIC[has_var(bic_tab$features, v)],
      na.rm = TRUE
    )
  )
}) |>
  dplyr::arrange(dplyr::desc(inclusion_wBIC))
readr::write_csv(incl_full, cache_path("phylo_variable_inclusion_full.csv"))

message("\n>> PHYLOGENETIC best model by BIC:")
print(dplyr::slice(bic_tab, 1))
message(">> delta-BIC <= ", DELTA_THRESHOLD, " set: ", nrow(bic_top), " models")
message("\n>> Phylogenetic variable inclusion (wBIC):")
print(incl_full, n = nrow(incl_full))

# -----------------------------------------------------------------------------
# STEP 6: Side-by-side with the non-phylogenetic result (if 03 has been run)
# -----------------------------------------------------------------------------
np <- tryCatch(
  readr::read_csv("output/tables/BIC_model_table.csv", show_col_types = FALSE),
  error = \(e) NULL
)
if (!is.null(np)) {
  cmp <- dplyr::full_join(
    dplyr::transmute(
      np,
      features,
      nonphylo_rank = rank,
      nonphylo_dBIC = delta_BIC
    ),
    dplyr::transmute(
      bic_tab,
      features,
      phylo_rank = rank,
      phylo_dBIC = delta_BIC
    ),
    by = "features"
  ) |>
    dplyr::arrange(phylo_rank)
  readr::write_csv(cmp, "output/tables/phylo_vs_nonphylo_topset.csv")
  message(
    "\n>> Wrote output/tables/phylo_vs_nonphylo_topset.csv (compare rankings)."
  )
}

message("\n>> 10_phylo_model_selection.R complete.")
