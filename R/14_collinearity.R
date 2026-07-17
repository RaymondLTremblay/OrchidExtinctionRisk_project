# =============================================================================
# 14_collinearity.R
# =============================================================================
# PURPOSE (2026 revision — addresses Reviewer 2, lines 160–161 / R2-R01):
#   Test collinearity among the seven floral CV predictors so the decision to
#   interpret single-trait models is justified.
#
#   DISTRIBUTIONAL NOTE: the CVs are bounded at zero and strongly right-skewed
#   (skew +1.5 to +6.2; Shapiro p < 1e-9 for all seven), so they are NOT bivariate
#   normal. We therefore report SPEARMAN (rank) correlations as the primary measure
#   — robust to skew and monotonic non-linearity, and consistent with the Spearman
#   coefficient already reported for the labellum pair in the Discussion. Pearson
#   is reported alongside for completeness.
#
#   VIF is, by construction, a linear-model diagnostic (variance inflation of the
#   coefficients as the predictors enter the logistic models, which are linear on
#   the logit scale). We report the linear-model VIF and, as a conservative
#   sensitivity check, a rank-based VIF computed on rank-transformed predictors.
#
#   Interpretation guide: VIF < 5 acceptable; 5–10 moderate; > 10 serious.
#   The pipeline already filtered pairs at |r| >= 0.90.
#
# INPUTS : cache/imp_train.rds, cache/all_preds.rds
# OUTPUTS: output/tables/collinearity_correlation_matrix.csv   (Spearman, primary)
#          output/tables/collinearity_correlation_pearson.csv
#          output/tables/collinearity_vif.csv
#          output/tables/collinearity_normality.csv
#          output/figures/FigS_correlation_heatmap.png          (Spearman, lower triangle)
# =============================================================================

source("R/00_config.R")
library(ggplot2)

section("14_collinearity.R — Spearman correlation + VIF (pooled over m); non-normal CVs")

imp_train <- cache_read("imp_train.rds")
all_preds <- cache_read("all_preds.rds")
stopifnot(!is.null(imp_train), !is.null(all_preds))
m <- imp_train$m

# -----------------------------------------------------------------------------
# STEP 0: Distribution check (skewness + Shapiro) on observed CVs — documents
#          why Spearman is used.
# -----------------------------------------------------------------------------
skew <- function(x) { x <- x[is.finite(x)]; n <- length(x)
  m3 <- mean((x - mean(x))^3); (m3 / (stats::sd(x))^3) }
obs <- imp_train$data
norm_tab <- purrr::map_dfr(all_preds, function(v) {
  x <- obs[[v]]; x <- x[is.finite(x)]
  tibble::tibble(trait = v, n = length(x), skewness = round(skew(x), 2),
                 shapiro_p = signif(stats::shapiro.test(x)$p.value, 3))
})
readr::write_csv(norm_tab, "output/tables/collinearity_normality.csv")
message(">> Distribution of observed CVs (all strongly right-skewed, non-normal):")
print(norm_tab)

# -----------------------------------------------------------------------------
# STEP 1: Pooled correlation matrices (mean across imputations) — Spearman + Pearson
# -----------------------------------------------------------------------------
pool_cor <- function(method) {
  acc <- matrix(0, length(all_preds), length(all_preds),
                dimnames = list(all_preds, all_preds))
  for (i in seq_len(m)) {
    X <- as.matrix(mice::complete(imp_train, i)[, all_preds, drop = FALSE])
    acc <- acc + stats::cor(X, method = method)
  }
  acc / m
}
cor_sp <- pool_cor("spearman")   # PRIMARY
cor_pe <- pool_cor("pearson")
readr::write_csv(tibble::as_tibble(round(cor_sp, 3), rownames = "trait"),
                 "output/tables/collinearity_correlation_matrix.csv")
readr::write_csv(tibble::as_tibble(round(cor_pe, 3), rownames = "trait"),
                 "output/tables/collinearity_correlation_pearson.csv")

offmax <- function(C) { d <- C; diag(d) <- NA; max(abs(d), na.rm = TRUE) }
message("\n>> Pooled SPEARMAN correlation matrix (primary):")
print(round(cor_sp, 2))
message(">> Max |Spearman r| = ", round(offmax(cor_sp), 3),
        "  | Max |Pearson r| = ", round(offmax(cor_pe), 3))

# -----------------------------------------------------------------------------
# STEP 2: VIF — linear-model (as fitted) and rank-based (sensitivity)
# -----------------------------------------------------------------------------
vif_linear <- matrix(NA_real_, m, length(all_preds), dimnames = list(NULL, all_preds))
vif_rank   <- matrix(NA_real_, m, length(all_preds), dimnames = list(NULL, all_preds))
for (i in seq_len(m)) {
  d <- mice::complete(imp_train, i)[, all_preds, drop = FALSE]
  dr <- as.data.frame(lapply(d, rank))
  for (j in all_preds) {
    others <- setdiff(all_preds, j)
    r2  <- summary(stats::lm(stats::reformulate(others, j), data = d))$r.squared
    r2r <- summary(stats::lm(stats::reformulate(others, j), data = dr))$r.squared
    vif_linear[i, j] <- 1 / (1 - r2)
    vif_rank[i, j]   <- 1 / (1 - r2r)
  }
}
vif_tab <- tibble::tibble(
  trait          = all_preds,
  VIF_linear     = round(colMeans(vif_linear, na.rm = TRUE), 3),
  VIF_rank_based = round(colMeans(vif_rank,   na.rm = TRUE), 3))
readr::write_csv(vif_tab, "output/tables/collinearity_vif.csv")
message("\n>> Variance inflation factors (linear = as fitted; rank = sensitivity):")
print(vif_tab)
message(">> Max VIF_linear = ", round(max(vif_tab$VIF_linear), 2),
        "  | Max VIF_rank = ", round(max(vif_tab$VIF_rank_based), 2))

# -----------------------------------------------------------------------------
# STEP 3: Spearman correlation heatmap (lower triangle only)
# -----------------------------------------------------------------------------
labs <- c(Cv_un_sepal_w = "Sepal width", Cv_un_sepal_l = "Sepal length",
          Cv_un_petal_w = "Petal width", Cv_un_petal_l = "Petal length",
          Cv_un_labellum_l = "Labellum length", Cv_un_labellum_w = "Labellum width",
          Cv_un_column_l = "Column length")
ord <- names(labs)
C <- cor_sp[ord, ord]
C[upper.tri(C)] <- NA                      # lower triangle only (no duplicates)
df <- as.data.frame(as.table(C)); names(df) <- c("x", "y", "r")
df <- df[is.finite(df$r), ]
df$x <- factor(labs[as.character(df$x)], levels = labs)
df$y <- factor(labs[as.character(df$y)], levels = rev(labs))

p <- ggplot(df, aes(x, y, fill = r)) +
  geom_tile(colour = "white") +
  geom_text(aes(label = sprintf("%.2f", r)), size = 3) +
  scale_fill_gradient2(low = "#2166AC", mid = "white", high = "#B2182B",
                       midpoint = 0, limits = c(-1, 1), name = "Spearman r") +
  labs(x = NULL, y = NULL) +
  theme_minimal(base_size = 11) +
  theme(axis.text.x = element_text(angle = 40, hjust = 1), panel.grid = element_blank())
dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)
ggsave("output/figures/FigS_correlation_heatmap.png", p, width = 6.5, height = 5.2, dpi = 300)
message("\n>> Spearman heatmap (lower triangle) saved to output/figures/FigS_correlation_heatmap.png")
message(">> 14_collinearity.R complete.")
