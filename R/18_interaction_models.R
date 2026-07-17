# =============================================================================
# 18_interaction_models.R
# =============================================================================
# PURPOSE (2026 revision — Reviewer 1 M01 + R03):
#   The reviewer asked whether a few TARGETED interaction models (not all
#   possible interactions) might be informative, and specifically suggested a
#   post-hoc petal-length CV x sepal-width CV model to confirm the single-trait
#   hierarchy. This script fits those a priori interaction models and compares
#   them, on the SAME class-weighted / MI-averaged BIC scale as the main
#   selection (03_model_selection.R), against the canonical single-trait models.
#
#   BIC is computed identically to 03: class-weighted logistic per imputation,
#   BIC = -2*logLik + k*log(n), averaged across the m = 100 imputations. BIC is
#   invariant to linear rescaling of predictors, so mean-centring the CVs (done
#   here to decorrelate main effects from their product) does not affect the
#   comparison. Interaction coefficients are pooled across imputations with
#   Rubin's rules.
#
#   EXPECTATION: adding an interaction adds parameters (k: 2 -> 4), so unless the
#   product term markedly improves fit, BIC will penalise it and the single-trait
#   petal-length model should remain best — confirming the reported hierarchy.
#
# INPUTS : cache/imp_train.rds
# OUTPUT : output/tables/interaction_models.csv
# =============================================================================

source("R/00_config.R")
suppressPackageStartupMessages({ library(dplyr); library(purrr); library(tibble) })

section("18_interaction_models.R -- targeted interaction / post-hoc models (R1 M01+R03)")

imp_train <- cache_read("imp_train.rds")
stopifnot(!is.null(imp_train))
M <- imp_train$m

make_weights <- make_weights_factory(
  mice::complete(imp_train, 1) |>
    dplyr::mutate(riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS)))

PL <- "Cv_un_petal_l"; SW <- "Cv_un_sepal_w"; LL <- "Cv_un_labellum_l"

# ---- fit one class-weighted logistic on imputation i ----
# builds a data frame with riesgo + mean-centred z1,z2,...; returns the glm (or try-error)
fit_one <- function(i, cols, interaction) {
  d <- mice::complete(imp_train, i)
  dd <- data.frame(riesgo = forcats::fct_relevel(d$riesgo, NEG_CLASS, POS_CLASS))
  zn <- paste0("z", seq_along(cols))
  for (j in seq_along(cols))
    dd[[zn[j]]] <- as.numeric(scale(d[[cols[j]]], center = TRUE, scale = FALSE))
  rhs <- if (interaction) paste(zn, collapse = " * ") else paste(zn, collapse = " + ")
  frm <- stats::as.formula(paste("riesgo ~", rhs))
  w <- make_weights(dd$riesgo)
  try(suppressWarnings(stats::glm(frm, data = dd, family = binomial(), weights = w)),
      silent = TRUE)
}

# ---- MI-averaged BIC (matches 03: BIC = -2 logLik + k log n) ----
score_bic <- function(cols, interaction) {
  bics <- rep(NA_real_, M); shown <- FALSE
  for (i in seq_len(M)) {
    f <- fit_one(i, cols, interaction)
    if (inherits(f, "try-error")) {
      if (!shown) { message("  !! glm error: ", attr(f, "condition")$message); shown <- TRUE }
      next
    }
    ll <- stats::logLik(f)
    bics[i] <- -2 * as.numeric(ll) + attr(ll, "df") * log(nrow(f$model))
  }
  mean(bics, na.rm = TRUE)
}

# ---- Rubin-pooled z1:z2 interaction term ----
pool_int <- function(cols) {
  qs <- us <- numeric(0)
  for (i in seq_len(M)) {
    f <- fit_one(i, cols, TRUE)
    if (inherits(f, "try-error")) next
    s <- summary(f)$coefficients
    if (!"z1:z2" %in% rownames(s)) next
    qs <- c(qs, s["z1:z2", 1]); us <- c(us, s["z1:z2", 2]^2)
  }
  if (length(qs) < 2) return(c(OR = NA, lo = NA, hi = NA, p = NA))
  mbar <- length(qs); qbar <- mean(qs); B <- var(qs)
  se <- sqrt(mean(us) + (1 + 1/mbar) * B); z <- qbar / se
  c(OR = exp(qbar), lo = exp(qbar - 1.96*se), hi = exp(qbar + 1.96*se), p = 2*pnorm(-abs(z)))
}

# ---- model set ----
section("Scoring models (MI-averaged BIC)")
models <- tibble(
  label = c("Petal-length CV (single)",
            "Sepal-width CV (single)",
            "Labellum-length CV (single)",
            "Petal-length + Sepal-width (additive)",
            "Petal-length x Sepal-width (interaction)",
            "Petal-length x Labellum-length (interaction)",
            "Sepal-width x Labellum-length (interaction)"),
  cols  = list(PL, SW, LL, c(PL,SW), c(PL,SW), c(PL,LL), c(SW,LL)),
  inter = c(FALSE,FALSE,FALSE,FALSE,TRUE,TRUE,TRUE)
)
models$BIC <- pmap_dbl(list(models$cols, models$inter), \(cl, it) score_bic(cl, it))
best <- models$BIC[models$label == "Petal-length CV (single)"]
models <- models |> mutate(dBIC_vs_petalL = round(BIC - best, 2), BIC = round(BIC, 2))

int_stats <- function(cols) {
  r <- pool_int(cols)
  sprintf("OR=%.3f [%.3f, %.3f], P=%.3f", r["OR"], r["lo"], r["hi"], r["p"])
}
models$interaction_term <- map2_chr(models$cols, models$inter,
  \(cl, it) if (it) int_stats(cl) else "")

out <- models |> select(label, BIC, dBIC_vs_petalL, interaction_term)
print(out, width = Inf)
readr::write_csv(out, "output/tables/interaction_models.csv")
message("\n>> dBIC_vs_petalL > 0 means WORSE than the single petal-length CV model. ",
        "Interaction terms with P > 0.05 and dBIC > 2 = no support for an interaction, ",
        "confirming the single-trait hierarchy.")
message(">> 18_interaction_models.R complete -- output/tables/interaction_models.csv")
