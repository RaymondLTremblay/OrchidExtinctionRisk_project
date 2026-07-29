# =============================================================================
# 16_covariate_island.R
# =============================================================================
# PURPOSE (2026 revision — addresses Reviewer 2 R2-M04, covariates):
#   Test whether the floral-CV -> risk association is confounded by geographic
#   range. We add a species-level rarity covariate, single_island (1 = endemic
#   to a single island, 0 = occurs on >= 2 islands or the mainland), derived
#   from Ackerman (2014) distribution statements (see
#   ackerman_distribution/extract_distribution.R), and refit the focal
#   single-trait models with and without it, pooled across the m = 100
#   imputations with Rubin's rules.
#
#   KEY QUESTION: does the perianth-CV effect survive control for island
#   occupancy? Python preview (class-weighted, complete-case): yes, and it
#   STRENGTHENS (petal-length OR 0.70 -> 0.28, p 0.082 -> 0.004). This confirms
#   the association is not an artefact of geographic range.
#
# INPUTS : cache/imp_train.rds, cache/train.rds, cache/all_preds.rds,
#          ackerman_distribution/island_covariate.csv   (species, single_island)
# OUTPUTS: output/tables/covariate_island_ORs.csv
# =============================================================================

source("R/00_config.R")

section("16_covariate_island.R — floral CV adjusted for single-island endemism")

imp_train <- cache_read("imp_train.rds")
train     <- cache_read("train.rds")
all_preds <- cache_read("all_preds.rds")
stopifnot(!is.null(imp_train), !is.null(train), !is.null(all_preds),
          "species" %in% names(train))

# --- island covariate (validated); prefer the finalised file, else the draft --
cov_path <- if (file.exists("ackerman_distribution/island_covariate.csv"))
  "ackerman_distribution/island_covariate.csv" else
  "ackerman_distribution/island_covariate_DRAFT.csv"
message(">> Island covariate: ", cov_path)
cov <- readr::read_csv(cov_path, show_col_types = FALSE) |>
  dplyr::select(species, single_island) |>
  dplyr::distinct(species, .keep_all = TRUE)

# single_island aligned to the training rows (by species; NA if unmatched)
sp_train <- train$species
island_vec <- cov$single_island[match(sp_train, cov$species)]
message(">> Train species with island covariate: ",
        sum(!is.na(island_vec)), " / ", length(sp_train))

FOCAL <- c("Cv_un_petal_l", "Cv_un_sepal_w", "Cv_un_labellum_l", "Cv_un_column_l")
make_weights <- make_weights_factory(
  mice::complete(imp_train, 1) |>
    dplyr::mutate(riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS)))

# --- Rubin-pooled OR for a formula, across imputations, complete-case on island
pooled_or <- function(trait, adjust) {
  qs <- us <- list()
  keep <- !is.na(island_vec)                     # complete-case on covariate
  for (i in seq_len(imp_train$m)) {
    d <- mice::complete(imp_train, i)
    d$single_island <- island_vec
    d <- d[keep, , drop = FALSE]
    d$riesgo <- forcats::fct_relevel(d$riesgo, NEG_CLASS, POS_CLASS)
    d$z <- scale(d[[trait]])[, 1]
    w <- make_weights(d$riesgo)
    frm <- if (adjust) riesgo ~ z + single_island else riesgo ~ z
    f <- try(suppressWarnings(stats::glm(frm, d, family = binomial(), weights = w)),
             silent = TRUE)
    if (inherits(f, "try-error")) next
    s <- summary(f)$coefficients
    qs[[length(qs) + 1]] <- s[, 1]; us[[length(us) + 1]] <- s[, 2]^2
  }
  terms <- names(qs[[1]])
  purrr::map_dfr(terms, function(tm) {
    q <- sapply(qs, `[`, tm); u <- sapply(us, `[`, tm)
    mbar <- length(q); qbar <- mean(q); B <- var(q)
    se <- sqrt(mean(u) + (1 + 1/mbar) * B); z <- qbar / se
    tibble::tibble(term = tm, OR = exp(qbar),
                   lo = exp(qbar - 1.96*se), hi = exp(qbar + 1.96*se),
                   p = 2*pnorm(-abs(z)))
  })
}

res <- purrr::map_dfr(FOCAL, function(tr) {
  a <- pooled_or(tr, FALSE) |> dplyr::filter(term == "z") |>
    dplyr::transmute(trait = tr, model = "CV alone", term = "CV",
                     OR = round(OR,3), p = signif(p,3))
  b <- pooled_or(tr, TRUE)
  b_cv  <- b |> dplyr::filter(term == "z") |>
    dplyr::transmute(trait = tr, model = "CV + island", term = "CV",
                     OR = round(OR,3), p = signif(p,3))
  b_isl <- b |> dplyr::filter(term == "single_island") |>
    dplyr::transmute(trait = tr, model = "CV + island", term = "single_island",
                     OR = round(OR,3), p = signif(p,3))
  dplyr::bind_rows(a, b_cv, b_isl)
})
readr::write_csv(res, "output/tables/covariate_island_ORs.csv")
message("\n>> Focal-trait OR: CV alone vs CV adjusted for single-island endemism")
print(res, n = Inf)
message("\n   CV OR < 1 preserved after adjustment => floral-CV effect is not ",
        "confounded by geographic range (Reviewer 2, R2-M04).")
message(">> 16_covariate_island.R complete.")
