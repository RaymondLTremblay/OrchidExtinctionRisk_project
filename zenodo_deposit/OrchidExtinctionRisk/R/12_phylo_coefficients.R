# =============================================================================
# 12_phylo_coefficients.R
# =============================================================================
# PURPOSE (2026 revision):
#   Extract the COEFFICIENT-level results (sign, SE, p-value) from phylogenetic
#   logistic regression for the focal models -- the piece 10_phylo_model_selection.R
#   did not report (it only pooled BIC for ranking).
#
#   WHY THIS MATTERS: phyloglm is the LESS AGGRESSIVE correction. Unlike a genus
#   random intercept (11), which treats all congeners as one exchangeable block,
#   phyloglm models residual correlation as a CONTINUOUS function of the tree and
#   ESTIMATES its strength (alpha) from the data. If phylogenetic structure is
#   weak, the correction relaxes toward an ordinary GLM. Reporting the estimated
#   alpha shows how hard the correction actually pulls -- it is not imposed.
#
#   Spectrum of correction strength:
#     03 ordinary GLM (none) < 12 phyloglm (data-driven, continuous) < 11 genus RE (blocks)
#
# INPUTS : cache/imp_train.rds, cache/train.rds, cache/all_preds.rds,
#          cache/phylo_tree_otl.rds
# OUTPUTS: output/tables/phylo_pooled_coefficients.csv
#          output/tables/phylo_alpha_summary.csv
# =============================================================================

source("R/00_config.R")
if (!requireNamespace("phylolm", quietly = TRUE))
  stop("Install 'phylolm' (install.packages('phylolm')).")
library(ape)

section("12_phylo_coefficients.R -- pooled phyloglm coefficients + alpha")

TREE_FILE <- "phylo_tree_otl.rds"
M_USE     <- M_IMPUTE       # imputations to pool over

imp_train <- cache_read("imp_train.rds")
all_preds <- cache_read("all_preds.rds")
train     <- cache_read("train.rds")
tree0     <- cache_read(TREE_FILE)
stopifnot(!is.null(imp_train), !is.null(all_preds), !is.null(train), !is.null(tree0))

sp_train <- train$species
in_tree  <- sp_train %in% tree0$tip.label
tree     <- ape::drop.tip(tree0, setdiff(tree0$tip.label, sp_train[in_tree]))
message(">> Train species on tree: ", sum(in_tree), " / ", length(sp_train))

# Focal models: single-trait perianth CVs, column CV (expect + sign), full 7.
focal <- list(
  petal_l    = "Cv_un_petal_l",
  sepal_w    = "Cv_un_sepal_w",
  labellum_l = "Cv_un_labellum_l",
  column_l   = "Cv_un_column_l",
  full7      = all_preds
)

# -----------------------------------------------------------------------------
# Fit one feature set across imputations; Rubin-pool coefficients; record alpha.
# -----------------------------------------------------------------------------
fit_phylo_pooled <- function(feats, label) {
  m <- min(M_USE, imp_train$m)
  ests <- list(); alphas <- numeric(0)
  frm <- stats::as.formula(paste("risk01 ~", paste(feats, collapse = " + ")))

  for (i in seq_len(m)) {
    d <- mice::complete(imp_train, i)
    d$species <- sp_train
    d <- d[in_tree, , drop = FALSE]
    dfit <- data.frame(
      risk01 = as.integer(factor(d$riesgo, levels = c(NEG_CLASS, POS_CLASS)) == POS_CLASS),
      d[, feats, drop = FALSE])
    rownames(dfit) <- d$species
    tr_i <- ape::drop.tip(tree, setdiff(tree$tip.label, rownames(dfit)))
    dfit <- dfit[tr_i$tip.label, , drop = FALSE]

    fit <- try(suppressWarnings(
      phylolm::phyloglm(frm, data = dfit, phy = tr_i,
                        method = "logistic_MPLE", btol = 20)), silent = TRUE)
    if (inherits(fit, "try-error")) next
    sm <- try(summary(fit)$coefficients, silent = TRUE)
    if (inherits(sm, "try-error")) next
    ests[[length(ests) + 1]] <- tibble::tibble(
      term = rownames(sm), est = sm[, "Estimate"], se = sm[, "StdErr"])
    if (!is.null(fit$alpha)) alphas <- c(alphas, fit$alpha)
  }
  if (length(ests) == 0) return(NULL)

  all_terms <- unique(unlist(lapply(ests, \(x) x$term)))
  pooled <- purrr::map_dfr(all_terms, function(tm) {
    qs <- sapply(ests, \(x) x$est[match(tm, x$term)])
    us <- sapply(ests, \(x) x$se [match(tm, x$term)])^2
    ok <- is.finite(qs) & is.finite(us); qs <- qs[ok]; us <- us[ok]
    mbar <- length(qs); qbar <- mean(qs); ubar <- mean(us)
    B <- if (mbar > 1) stats::var(qs) else 0
    se <- sqrt(ubar + (1 + 1 / mbar) * B); z <- qbar / se
    tibble::tibble(model = label, term = tm, estimate = qbar, std_error = se,
                   statistic = z, p_value = 2 * stats::pnorm(-abs(z)), m_used = mbar)
  })
  attr(pooled, "alpha_median") <- stats::median(alphas, na.rm = TRUE)
  pooled
}

coef_tab <- list(); alpha_tab <- list()
for (nm in names(focal)) {
  message(">> phyloglm: ", nm)
  r <- fit_phylo_pooled(focal[[nm]], nm)
  if (is.null(r)) { message("   all fits failed."); next }
  coef_tab[[nm]] <- r
  alpha_tab[[nm]] <- tibble::tibble(model = nm, alpha_median = attr(r, "alpha_median"))
}

coef_out  <- dplyr::bind_rows(coef_tab)
alpha_out <- dplyr::bind_rows(alpha_tab)
dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
readr::write_csv(coef_out,  "output/tables/phylo_pooled_coefficients.csv")
readr::write_csv(alpha_out, "output/tables/phylo_alpha_summary.csv")

message("\n>> Pooled phyloglm coefficients (CV terms only):")
print(dplyr::filter(coef_out, grepl("^Cv_un_", term)), n = Inf)
message("\n>> Estimated phylogenetic strength (median alpha; larger alpha = WEAKER ",
        "phylogenetic correlation in the OU model):")
print(alpha_out)
message("\n   Compare signs/p with the genus-GLMM (11) and ordinary GLM (03/04).")
message(">> 12_phylo_coefficients.R complete.")
