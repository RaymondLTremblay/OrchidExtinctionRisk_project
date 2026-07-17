# =============================================================================
# 11_glmm_robustness.R
# =============================================================================
# PURPOSE (2026 revision -- robustness for Handling Editor + Reviewer 2):
#   Complement the phylogenetic GLM (10) with a TAXONOMIC mixed model that keeps
#   the study's original class-weighting scheme. We refit the focal models as
#   class-weighted binomial GLMMs with a GENUS random intercept, pooling fixed
#   effects across the m imputations with Rubin's rules. If the CV coefficients
#   keep their sign and significance once genus-level clustering is absorbed by
#   the random effect, the trait-risk associations are not an artefact of a few
#   threatened-heavy genera.
#
#   phyloglm (10)  : true phylogeny + branch lengths, but UNWEIGHTED.
#   glmer   (11)   : genus random intercept + ORIGINAL class weights.
#   Together they bracket phylogenetic correction and class-imbalance handling.
#
# INPUTS : cache/imp_train.rds, cache/train.rds, cache/all_preds.rds,
#          cache/phylo_model_selection_BIC_top.csv (optional; from 10)
# OUTPUTS: output/tables/glmm_pooled_coefficients.csv
#          output/tables/glmm_genus_variance.csv
# =============================================================================

source("R/00_config.R")
if (!requireNamespace("lme4", quietly = TRUE))
  stop("Install 'lme4' (install.packages('lme4')).")

section("11_glmm_robustness.R -- genus random-effect, class-weighted GLMM")

imp_train <- cache_read("imp_train.rds")
all_preds <- cache_read("all_preds.rds")
train     <- cache_read("train.rds")
stopifnot(!is.null(imp_train), !is.null(all_preds), !is.null(train))
stopifnot(all(c("species", "genero") %in% names(train)))

gen_train <- train$genero   # row-aligned to completed imputations
make_weights <- make_weights_factory(
  mice::complete(imp_train, 1) |>
    dplyr::mutate(riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS)))

# -----------------------------------------------------------------------------
# Model set to refit: the focal single-trait models + the full model, plus any
# phylo top-set models (if 10 has been run).
# -----------------------------------------------------------------------------
focal <- list(
  petal_l    = "Cv_un_petal_l",
  sepal_w    = "Cv_un_sepal_w",
  labellum_l = "Cv_un_labellum_l",
  full7      = all_preds
)
phylo_top <- tryCatch(
  readr::read_csv("cache/phylo_model_selection_BIC_top.csv", show_col_types = FALSE),
  error = \(e) NULL)
if (!is.null(phylo_top)) {
  extra <- strsplit(phylo_top$features, " \\+ ")
  names(extra) <- paste0("phyloTop", seq_along(extra))
  focal <- c(focal, extra)
}

# -----------------------------------------------------------------------------
# Fit one feature set across imputations; Rubin-pool the fixed effects.
# -----------------------------------------------------------------------------
fit_glmm_pooled <- function(feats, label) {
  m <- imp_train$m
  ests <- list(); genus_sd <- numeric(0); n_sing <- 0L
  frm <- stats::as.formula(
    paste("risk01 ~", paste(feats, collapse = " + "), "+ (1 | genero)"))

  for (i in seq_len(m)) {
    d <- mice::complete(imp_train, i)
    d$genero <- gen_train
    d$riesgo <- forcats::fct_relevel(d$riesgo, NEG_CLASS, POS_CLASS)
    d$risk01 <- as.integer(d$riesgo == POS_CLASS)
    w <- make_weights(d$riesgo)

    fit <- try(suppressWarnings(lme4::glmer(
      frm, data = d, family = stats::binomial(), weights = w,
      control = lme4::glmerControl(optimizer = "bobyqa",
                                   optCtrl = list(maxfun = 2e5)))),
      silent = TRUE)
    if (inherits(fit, "try-error")) next
    if (isTRUE(lme4::isSingular(fit))) n_sing <- n_sing + 1L

    fe <- lme4::fixef(fit)
    se <- sqrt(diag(as.matrix(stats::vcov(fit))))
    ests[[length(ests) + 1]] <- tibble::tibble(term = names(fe),
                                               est = fe, se = se[names(fe)])
    vc <- as.data.frame(lme4::VarCorr(fit))
    genus_sd <- c(genus_sd, vc$sdcor[vc$grp == "genero"])
  }
  if (length(ests) == 0) return(NULL)

  # Rubin's rules per term
  all_terms <- unique(unlist(lapply(ests, \(x) x$term)))
  pooled <- purrr::map_dfr(all_terms, function(tm) {
    qs <- sapply(ests, \(x) x$est[match(tm, x$term)])
    us <- sapply(ests, \(x) x$se [match(tm, x$term)])^2
    ok <- is.finite(qs) & is.finite(us); qs <- qs[ok]; us <- us[ok]
    mbar <- length(qs)
    qbar <- mean(qs); ubar <- mean(us)
    B <- if (mbar > 1) stats::var(qs) else 0
    Tt <- ubar + (1 + 1 / mbar) * B
    se <- sqrt(Tt)
    z  <- qbar / se
    tibble::tibble(model = label, term = tm,
                   estimate = qbar, std_error = se,
                   statistic = z, p_value = 2 * stats::pnorm(-abs(z)),
                   m_used = mbar)
  })
  attr(pooled, "genus_sd") <- median(genus_sd, na.rm = TRUE)
  attr(pooled, "n_singular") <- n_sing
  pooled
}

coef_tab <- list(); var_tab <- list()
for (nm in names(focal)) {
  message(">> Fitting GLMM: ", nm, "  (", paste(focal[[nm]], collapse = " + "), ")")
  res <- fit_glmm_pooled(focal[[nm]], nm)
  if (is.null(res)) { message("   all fits failed."); next }
  coef_tab[[nm]] <- res
  var_tab[[nm]] <- tibble::tibble(
    model = nm, genus_sd = attr(res, "genus_sd"),
    n_singular = attr(res, "n_singular"))
}

coef_out <- dplyr::bind_rows(coef_tab)
var_out  <- dplyr::bind_rows(var_tab)
dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
readr::write_csv(coef_out, "output/tables/glmm_pooled_coefficients.csv")
readr::write_csv(var_out,  "output/tables/glmm_genus_variance.csv")

message("\n>> Pooled fixed effects (CV terms only):")
print(dplyr::filter(coef_out, grepl("^Cv_un_", term)), n = Inf)
message("\n>> Genus random-effect SD (median across imputations):")
print(var_out)
message("\n   Compare CV-term signs and p-values with the non-phylogenetic ",
        "results in output/tables/. Sign preserved + still significant => robust.")

message("\n>> 11_glmm_robustness.R complete.")
