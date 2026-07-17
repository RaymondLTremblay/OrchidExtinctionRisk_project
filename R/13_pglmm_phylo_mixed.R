# =============================================================================
# 13_pglmm_phylo_mixed.R
# =============================================================================
# PURPOSE (2026 revision -- the "less aggressive" mixed model the author asked for):
#   A genus random intercept (11) forces every congener toward one shared baseline
#   -- too strong for orchids, where a genus can span very different lip forms and
#   pollination systems. This script keeps the MIXED-MODEL framing but replaces the
#   genus block with a PHYLOGENETIC random effect: a species-level random effect
#   whose covariance is the phylogenetic covariance matrix. Related species are then
#   correlated only in proportion to shared branch length -- not forced identical.
#
#   To isolate the effect of the random-effect STRUCTURE, we fit BOTH on the same
#   (unweighted) data for each focal trait:
#     (A) (1 | sp__)   phylogenetic covariance from the OTL tree   <- gentle
#     (B) (1 | genus)  discrete genus block                        <- aggressive (cf 11)
#   Any change in the trait coefficient between A and B is due only to the RE.
#
#   NOTE: pglmm does not take class weights (like phyloglm), so this is unweighted;
#   it complements the class-weighted genus-GLMM in 11 and the phyloglm in 12.
#
# INPUTS : cache/imp_train.rds, cache/train.rds, cache/all_preds.rds,
#          cache/phylo_tree_otl.rds
# OUTPUTS: output/tables/pglmm_pooled_coefficients.csv
#          output/tables/pglmm_variance_components.csv
# =============================================================================

source("R/00_config.R")
if (!requireNamespace("phyr", quietly = TRUE))
  stop("Install 'phyr' (install.packages('phyr')).")
library(ape)

section("13_pglmm_phylo_mixed.R -- phylogenetic vs genus-block random effect")

TREE_FILE <- "phylo_tree_otl.rds"
M_USE     <- M_IMPUTE

imp_train <- cache_read("imp_train.rds")
all_preds <- cache_read("all_preds.rds")
train     <- cache_read("train.rds")
tree0     <- cache_read(TREE_FILE)
stopifnot(!is.null(imp_train), !is.null(all_preds), !is.null(train), !is.null(tree0))

sp_train  <- train$species
gen_train <- train$genero
in_tree   <- sp_train %in% tree0$tip.label
tree      <- ape::drop.tip(tree0, setdiff(tree0$tip.label, sp_train[in_tree]))
tree$node.label <- NULL
message(">> Train species on tree: ", sum(in_tree), " / ", length(sp_train))

focal <- list(
  petal_l    = "Cv_un_petal_l",
  sepal_w    = "Cv_un_sepal_w",
  labellum_l = "Cv_un_labellum_l",
  column_l   = "Cv_un_column_l"
)

# Extract fixed-effect estimate + SE for a fitted pglmm (robust to slot naming).
pglmm_fixef <- function(fit) {
  B   <- as.matrix(fit$B); se <- as.numeric(fit$B.se)
  tibble::tibble(term = rownames(B), est = as.numeric(B[, 1]), se = se)
}
# Phylogenetic variance component (first random effect = sp__).
pglmm_phylovar <- function(fit) {
  v <- tryCatch(as.numeric(fit$s2r), error = \(e) NA_real_)
  if (length(v) == 0) NA_real_ else v[1]
}

# Fit one trait, one RE structure, pooled over imputations (Rubin's rules).
fit_pooled <- function(trait, re = c("phylo", "genus")) {
  re <- match.arg(re)
  m <- min(M_USE, imp_train$m)
  ests <- list(); vars <- numeric(0)
  rhs <- if (re == "phylo") "(1 | sp__)" else "(1 | genus)"
  frm <- stats::as.formula(paste("risk01 ~", trait, "+", rhs))

  for (i in seq_len(m)) {
    d <- mice::complete(imp_train, i)
    d$sp <- sp_train; d$genus <- gen_train
    d <- d[in_tree, , drop = FALSE]
    d$risk01 <- as.integer(factor(d$riesgo, levels = c(NEG_CLASS, POS_CLASS)) == POS_CLASS)
    d$sp <- factor(d$sp); d$genus <- factor(d$genus)

    fit <- try(suppressWarnings(
      phyr::pglmm(frm, data = d, family = "binomial",
                  cov_ranef = if (re == "phylo") list(sp = tree) else NULL,
                  REML = FALSE)), silent = TRUE)
    if (inherits(fit, "try-error")) next
    fx <- try(pglmm_fixef(fit), silent = TRUE)
    if (inherits(fx, "try-error")) next
    ests[[length(ests) + 1]] <- fx
    vars <- c(vars, pglmm_phylovar(fit))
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
    tibble::tibble(trait = trait, re = re, term = tm, estimate = qbar,
                   std_error = se, statistic = z,
                   p_value = 2 * stats::pnorm(-abs(z)), m_used = mbar)
  })
  attr(pooled, "var_med") <- stats::median(vars, na.rm = TRUE)
  pooled
}

coef_tab <- list(); var_tab <- list()
for (nm in names(focal)) for (re in c("phylo", "genus")) {
  message(">> pglmm: ", nm, "  RE = ", re)
  r <- fit_pooled(focal[[nm]], re)
  if (is.null(r)) { message("   all fits failed."); next }
  key <- paste(nm, re, sep = "_")
  coef_tab[[key]] <- r
  var_tab[[key]] <- tibble::tibble(trait = focal[[nm]], re = re,
                                   re_variance = attr(r, "var_med"))
}

coef_out <- dplyr::bind_rows(coef_tab)
var_out  <- dplyr::bind_rows(var_tab)
dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
readr::write_csv(coef_out, "output/tables/pglmm_pooled_coefficients.csv")
readr::write_csv(var_out,  "output/tables/pglmm_variance_components.csv")

message("\n>> Trait coefficients: phylogenetic RE vs genus-block RE")
print(dplyr::filter(coef_out, grepl("^Cv_un_", term)) |>
        dplyr::select(trait, re, estimate, std_error, p_value), n = Inf)
message("\n>> Random-effect variance absorbed (median across imputations):")
print(var_out)
message("\n   If the phylo-RE coefficients are larger / more significant than the ",
        "genus-RE ones, the genus block was over-absorbing -- congeners are NOT ",
        "as exchangeable as a genus intercept assumes.")
message(">> 13_pglmm_phylo_mixed.R complete.")
