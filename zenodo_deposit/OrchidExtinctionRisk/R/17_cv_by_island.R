# =============================================================================
# 17_cv_by_island.R
# =============================================================================
# PURPOSE (2026 revision, exploratory follow-up to R2-M04):
#   Test whether within-species floral CV DIFFERS between single-island endemics
#   and more widespread species. This is the complement to 16_covariate_island.R
#   (which showed the CV -> risk effect SURVIVES control for island). A positive
#   CV-by-island difference (endemics higher CV) would explain WHY the adjusted
#   OR strengthens: island endemism would act as a SUPPRESSOR (positively linked
#   to both risk and CV), so the marginal CV -> risk test is conservative.
#
#   The observed-data / complete-case screen (Python preview) found endemics
#   tend toward HIGHER CV, nominally significant for petal-width and
#   labellum-width. Three concerns motivate this script:
#     Q1 PHYLOGENY   -- single-island endemism is clade-structured; species are
#                       not independent. Estimate signal, then test island under
#                       a phylogenetic model.
#     Q2 MULTIPLICITY-- 7 correlated traits; Bonferroni is the wrong tool.
#                       Use Westfall-Young maxT (correlation-aware FWER) + FDR.
#     Q3 MISSINGNESS -- endemics are missing 1.5-3x more data; complete-case may
#                       be biased. Use MICE (m=100) pooling and a missingness-
#                       preserving (threat-stratified) permutation null.
#
# NOTE: exploratory. Nothing here is written into the MS/supplement yet.
#
# INPUTS : cache/imp_train.rds, cache/train.rds, cache/phylo_tree_otl.rds,
#          data/processed/orchid_clean.csv,
#          ackerman_distribution/island_covariate.csv  (species, single_island)
# OUTPUTS: output/tables/cv_by_island_signal.csv        (Pagel lambda, Blomberg K)
#          output/tables/cv_by_island_completecase.csv  (delta, MWU, WY, BH, BY)
#          output/tables/cv_by_island_phylo.csv         (PGLS + phylANOVA)
#          output/tables/cv_by_island_mice.csv          (Rubin-pooled island beta)
#          output/tables/cv_by_island_mice_maxT.csv     (MICE-pooled WY maxT)
#          output/tables/cv_by_island_missMC.csv        (missingness-aware null)
# =============================================================================

source("R/00_config.R")
suppressPackageStartupMessages({
  library(ape); library(dplyr); library(purrr); library(tibble)
})

section("17_cv_by_island.R -- does floral CV differ by single-island endemism?")

# -----------------------------------------------------------------------------
# TUNING (edit here)
# -----------------------------------------------------------------------------
B_WY        <- 10000L   # permutations for Westfall-Young maxT (complete-case)
M_MICE      <- M_IMPUTE # imputations for Rubin pooling (100)
M_MICE_PERM <- 25L      # imputations used inside the MICE x maxT loop (runtime)
B_MICE_WY   <- 2000L    # permutations per imputation in the MICE x maxT loop
B_MISS      <- 10000L   # threat-stratified (missingness-aware) permutations
NSIM_PHYLO  <- 1000L    # simulations for phytools::phylANOVA
set.seed(SEED)

USE_LOG_CV  <- TRUE     # CVs are right-skewed; analyse on log scale for
                        # parametric/phylo models (rank-based tests are invariant)

# -----------------------------------------------------------------------------
# LOAD + ALIGN
# -----------------------------------------------------------------------------
imp_train <- cache_read("imp_train.rds")
train     <- cache_read("train.rds")
tree0     <- cache_read("phylo_tree_otl.rds")
clean     <- readr::read_csv("data/processed/orchid_clean.csv", show_col_types = FALSE)
stopifnot(!is.null(imp_train), !is.null(train), !is.null(tree0),
          "species" %in% names(train))

cov_path <- if (file.exists("ackerman_distribution/island_covariate.csv"))
  "ackerman_distribution/island_covariate.csv" else
  "ackerman_distribution/island_covariate_DRAFT.csv"
cov <- readr::read_csv(cov_path, show_col_types = FALSE) |>
  dplyr::select(species, single_island) |>
  dplyr::distinct(species, .keep_all = TRUE)

sp_train   <- train$species
island_vec <- cov$single_island[match(sp_train, cov$species)]   # aligned to train rows
keep_isl   <- !is.na(island_vec)
message(">> Train species with island covariate: ", sum(keep_isl), " / ", length(sp_train))

traits <- TRAIT_COLS
tlab   <- function(x) sub("^Cv_un_", "", x)

# helper: (optionally) log-transform a CV vector, dropping non-finite
tx <- function(v) if (USE_LOG_CV) log(v) else v

# Cliff's delta: negative = endemics (island==1) LOWER CV
cliffs_delta <- function(end, wide) {
  if (length(end) < 3 || length(wide) < 3) return(NA_real_)
  gt <- sum(outer(end, wide, `>`)); lt <- sum(outer(end, wide, `<`))
  (gt - lt) / (length(end) * length(wide))
}

# =============================================================================
# SECTION 1 -- Phylogenetic signal in each CV trait  (Q1 groundwork)
# If lambda ~ 0, phylogenetic control is unnecessary for that trait.
# =============================================================================
section("1. Phylogenetic signal (Pagel lambda, Blomberg K) per CV trait")

sig_tbl <- NULL
if (!requireNamespace("phytools", quietly = TRUE)) {
  message("!! phytools not installed -- skipping signal + phylANOVA. ",
          "install.packages('phytools')")
} else {
  sig_tbl <- purrr::map_dfr(traits, function(tr) {
    d <- clean |> dplyr::select(species, val = dplyr::all_of(tr)) |>
      dplyr::filter(is.finite(val))
    d <- d[d$species %in% tree0$tip.label, ]
    x <- setNames(tx(d$val), d$species)
    tri <- ape::drop.tip(tree0, setdiff(tree0$tip.label, names(x)))
    x <- x[tri$tip.label]
    lam <- try(phytools::phylosig(tri, x, method = "lambda", test = TRUE), silent = TRUE)
    kk  <- try(phytools::phylosig(tri, x, method = "K",      test = TRUE, nsim = NSIM_PHYLO), silent = TRUE)
    tibble(trait = tlab(tr), n = length(x),
           lambda   = if (!inherits(lam, "try-error")) lam$lambda else NA_real_,
           lambda_p = if (!inherits(lam, "try-error")) lam$P      else NA_real_,
           K        = if (!inherits(kk,  "try-error")) kk$K       else NA_real_,
           K_p      = if (!inherits(kk,  "try-error")) kk$P       else NA_real_)
  })
  print(sig_tbl)
  readr::write_csv(sig_tbl, "output/tables/cv_by_island_signal.csv")
}

# =============================================================================
# SECTION 2 -- Complete-case effect sizes + correlation-aware multiplicity (Q2)
# Cliff's delta + Mann-Whitney; Westfall-Young maxT (permute island label,
# preserves the CV covariance -> far less conservative than Bonferroni);
# Benjamini-Hochberg and Benjamini-Yekutieli FDR for comparison.
# =============================================================================
section("2. Complete-case: Cliff's delta, MWU, Westfall-Young maxT, BH/BY FDR")

cc <- lapply(traits, function(tr) {
  v <- train[[tr]]; ok <- keep_isl & is.finite(v)
  list(end = v[ok & island_vec == 1], wide = v[ok & island_vec == 0])
})
names(cc) <- traits

obs_delta <- vapply(cc, function(z) cliffs_delta(z$end, z$wide), numeric(1))
obs_mwup  <- vapply(traits, function(tr) {
  z <- cc[[tr]]
  if (length(z$end) < 3 || length(z$wide) < 3) return(NA_real_)
  suppressWarnings(stats::wilcox.test(z$end, z$wide)$p.value)
}, numeric(1))

# Westfall-Young maxT via label permutation (uses |delta| as the statistic)
lab <- island_vec[keep_isl]
vals_keep <- lapply(traits, function(tr) {
  v <- train[[tr]][keep_isl]; list(v = v, ok = is.finite(v))
})
names(vals_keep) <- traits
maxnull <- numeric(B_WY)
ge_cnt  <- setNames(numeric(length(traits)), traits)
for (b in seq_len(B_WY)) {
  lp <- sample(lab)
  dperm <- vapply(traits, function(tr) {
    z <- vals_keep[[tr]]; l <- lp[z$ok]; v <- z$v[z$ok]
    cliffs_delta(v[l == 1], v[l == 0])
  }, numeric(1))
  ad <- abs(dperm)
  maxnull[b] <- max(ad, na.rm = TRUE)
  ge_cnt <- ge_cnt + (ad >= abs(obs_delta))
}
wy_p    <- (vapply(obs_delta, function(o) sum(maxnull >= abs(o)), numeric(1)) + 1) / (B_WY + 1)
perm_p  <- (ge_cnt + 1) / (B_WY + 1)
bh_q    <- stats::p.adjust(obs_mwup, method = "BH")
by_q    <- stats::p.adjust(obs_mwup, method = "BY")
omni_p  <- (sum(maxnull >= max(abs(obs_delta), na.rm = TRUE)) + 1) / (B_WY + 1)

cc_tbl <- tibble(
  trait   = tlab(traits),
  n_end   = vapply(cc, function(z) length(z$end), integer(1)),
  n_wide  = vapply(cc, function(z) length(z$wide), integer(1)),
  cliff_d = round(obs_delta, 3),
  p_mwu   = signif(obs_mwup, 3),
  perm_p  = round(perm_p, 4),
  WY_maxT = round(wy_p, 4),
  BH_q    = round(bh_q, 3),
  BY_q    = round(by_q, 3)
)
print(cc_tbl)
message(sprintf(">> Omnibus max|delta| permutation p = %.4f", omni_p))
readr::write_csv(cc_tbl, "output/tables/cv_by_island_completecase.csv")

# =============================================================================
# SECTION 3 -- Phylogenetically controlled island test (Q1)
# PGLS: (log)CV ~ island with corPagel (lambda estimated); island beta + p.
# phylANOVA cross-check: simulation-based, distribution-robust.
# Both complete-case per trait (phylo models require complete tips).
# =============================================================================
section("3. Phylogenetic control: PGLS (corPagel) + phylANOVA")

phylo_tbl <- purrr::map_dfr(traits, function(tr) {
  d <- clean |> dplyr::transmute(species, val = .data[[tr]])
  d$island <- cov$single_island[match(d$species, cov$species)]
  d <- d |> dplyr::filter(is.finite(val), !is.na(island),
                          species %in% tree0$tip.label)
  d$y  <- tx(d$val)
  d$island <- factor(d$island, levels = c(0, 1), labels = c("widespread", "endemic"))
  tri <- ape::drop.tip(tree0, setdiff(tree0$tip.label, d$species))
  d <- d[match(tri$tip.label, d$species), ]

  # --- PGLS with estimated Pagel's lambda ---
  pgls_beta <- pgls_p <- pgls_lambda <- NA_real_
  if (requireNamespace("nlme", quietly = TRUE)) {
    fit <- try(nlme::gls(y ~ island, data = d,
                         correlation = ape::corPagel(1, phy = tri, form = ~ species, fixed = FALSE),
                         method = "ML"), silent = TRUE)
    if (!inherits(fit, "try-error")) {
      cf <- summary(fit)$tTable
      pgls_beta   <- cf["islandendemic", "Value"]
      pgls_p      <- cf["islandendemic", "p-value"]
      pgls_lambda <- tryCatch(as.numeric(coef(fit$modelStruct$corStruct, unconstrained = FALSE)),
                              error = function(e) NA_real_)
    }
  }

  # --- phylANOVA cross-check ---
  pan_F <- pan_p <- NA_real_
  if (requireNamespace("phytools", quietly = TRUE)) {
    x <- setNames(d$island, d$species); y <- setNames(d$y, d$species)
    pa <- try(phytools::phylANOVA(tri, x, y, nsim = NSIM_PHYLO, posthoc = FALSE), silent = TRUE)
    if (!inherits(pa, "try-error")) { pan_F <- pa$F; pan_p <- pa$Pf }
  }

  tibble(trait = tlab(tr), n = nrow(d),
         pgls_beta = round(pgls_beta, 3), pgls_lambda = round(pgls_lambda, 3),
         pgls_p = signif(pgls_p, 3),
         phylANOVA_F = round(pan_F, 3), phylANOVA_p = signif(pan_p, 3))
})
print(phylo_tbl)
readr::write_csv(phylo_tbl, "output/tables/cv_by_island_phylo.csv")

# =============================================================================
# SECTION 4 -- MICE-pooled island effect (Q3)
# Per imputation: lm( (log)CV ~ island ); Rubin-pool the island coefficient.
# Uses all m=100 imputations so missing CVs are handled, not dropped.
# Also summarises Cliff's delta across imputations (distributional pooling).
# =============================================================================
section("4. MICE-pooled island effect (Rubin's rules over m = 100)")

mice_one <- function(tr) {
  qs <- us <- numeric(0); deltas <- numeric(0)
  m <- min(M_MICE, imp_train$m)
  for (i in seq_len(m)) {
    d <- mice::complete(imp_train, i)
    d$island <- island_vec
    d <- d[keep_isl, , drop = FALSE]
    y <- tx(d[[tr]]); isl <- d$island
    ok <- is.finite(y); y <- y[ok]; isl <- isl[ok]
    if (length(unique(isl)) < 2) next
    fit <- try(stats::lm(y ~ isl), silent = TRUE)
    if (inherits(fit, "try-error")) next
    s <- summary(fit)$coefficients
    if (!"isl" %in% rownames(s)) next
    qs <- c(qs, s["isl", 1]); us <- c(us, s["isl", 2]^2)
    deltas <- c(deltas, cliffs_delta(y[isl == 1], y[isl == 0]))
  }
  if (length(qs) < 2) return(NULL)
  mbar <- length(qs); qbar <- mean(qs); B <- stats::var(qs)
  se <- sqrt(mean(us) + (1 + 1/mbar) * B); z <- qbar / se
  tibble(trait = tlab(tr), beta_island = round(qbar, 3),
         se = round(se, 3), p = signif(2 * stats::pnorm(-abs(z)), 3),
         delta_med = round(stats::median(deltas, na.rm = TRUE), 3),
         delta_lo  = round(stats::quantile(deltas, 0.025, na.rm = TRUE), 3),
         delta_hi  = round(stats::quantile(deltas, 0.975, na.rm = TRUE), 3))
}
mice_tbl <- purrr::map_dfr(traits, mice_one)
# FDR across traits on the pooled p-values
mice_tbl$BH_q <- round(stats::p.adjust(mice_tbl$p, "BH"), 3)
print(mice_tbl)
readr::write_csv(mice_tbl, "output/tables/cv_by_island_mice.csv")

# =============================================================================
# SECTION 5 -- MICE x Westfall-Young maxT (Q2 + Q3 together)
# Within each of M_MICE_PERM imputations run a maxT permutation over the full
# (imputed) data; pool the maxT-adjusted p per trait across imputations
# (Licht-Rubin: mean of adjusted p). Handles missingness AND multiplicity AND
# trait correlation in one procedure.
# =============================================================================
section("5. MICE-pooled Westfall-Young maxT")

adj_p_mat <- matrix(NA_real_, nrow = length(traits), ncol = M_MICE_PERM,
                    dimnames = list(tlab(traits), NULL))
m_use <- min(M_MICE_PERM, imp_train$m)
for (i in seq_len(m_use)) {
  d <- mice::complete(imp_train, i)
  d$island <- island_vec
  d <- d[keep_isl, , drop = FALSE]
  Y <- lapply(traits, function(tr) tx(d[[tr]]))
  names(Y) <- traits
  isl <- d$island
  obs_d_i <- vapply(traits, function(tr) {
    y <- Y[[tr]]; cliffs_delta(y[isl == 1], y[isl == 0])
  }, numeric(1))
  mx <- numeric(B_MICE_WY); ge <- setNames(numeric(length(traits)), traits)
  for (b in seq_len(B_MICE_WY)) {
    lp <- sample(isl)
    dd <- vapply(traits, function(tr) {
      y <- Y[[tr]]; cliffs_delta(y[lp == 1], y[lp == 0])
    }, numeric(1))
    mx[b] <- max(abs(dd), na.rm = TRUE)
    ge <- ge + (abs(dd) >= abs(obs_d_i))
  }
  adj_p_mat[, i] <- (vapply(obs_d_i, function(o) sum(mx >= abs(o)), numeric(1)) + 1) / (B_MICE_WY + 1)
}
mice_maxT <- tibble(trait = tlab(traits),
                    WY_maxT_pooled = round(rowMeans(adj_p_mat, na.rm = TRUE), 4),
                    WY_maxT_median = round(apply(adj_p_mat, 1, stats::median, na.rm = TRUE), 4))
print(mice_maxT)
readr::write_csv(mice_maxT, "output/tables/cv_by_island_mice_maxT.csv")

# =============================================================================
# SECTION 6 -- Missingness-aware null (Q3, direct)
# Threat-stratified label permutation on the OBSERVED data: permute island
# WITHIN riesgo strata, keeping each species' actual missing cells fixed. This
# preserves the threat<->missingness coupling (endemics are more missing partly
# because they are more Threatened) and asks whether the observed CV difference
# exceeds what differential missingness alone can manufacture.
# =============================================================================
section("6. Missingness-aware (threat-stratified) permutation null")

ri <- train$riesgo[keep_isl]
strata <- split(seq_along(lab), ri)          # index sets by threat class
strat_perm <- function(l) {
  out <- l
  for (idx in strata) out[idx] <- sample(l[idx])
  out
}
maxnull_s <- numeric(B_MISS); ge_s <- setNames(numeric(length(traits)), traits)
for (b in seq_len(B_MISS)) {
  lp <- strat_perm(lab)
  dd <- vapply(traits, function(tr) {
    z <- vals_keep[[tr]]; l <- lp[z$ok]; v <- z$v[z$ok]
    cliffs_delta(v[l == 1], v[l == 0])
  }, numeric(1))
  ad <- abs(dd)
  maxnull_s[b] <- max(ad, na.rm = TRUE)
  ge_s <- ge_s + (ad >= abs(obs_delta))
}
miss_tbl <- tibble(trait = tlab(traits),
                   cliff_d = round(obs_delta, 3),
                   strat_perm_p = round((ge_s + 1) / (B_MISS + 1), 4),
                   strat_WY_maxT = round((vapply(obs_delta, function(o)
                     sum(maxnull_s >= abs(o)), numeric(1)) + 1) / (B_MISS + 1), 4))
omni_s <- (sum(maxnull_s >= max(abs(obs_delta), na.rm = TRUE)) + 1) / (B_MISS + 1)
print(miss_tbl)
message(sprintf(">> Threat-stratified omnibus max|delta| p = %.4f", omni_s))
readr::write_csv(miss_tbl, "output/tables/cv_by_island_missMC.csv")

section("17_cv_by_island.R complete -- see output/tables/cv_by_island_*.csv")
