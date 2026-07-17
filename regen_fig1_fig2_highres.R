#!/usr/bin/env Rscript
# =============================================================================
# regen_fig1_fig2_highres.R
# -----------------------------------------------------------------------------
# Regenerate Figure 1 (marginal CV effects) and Figure 2 (MCCV performance)
# at high resolution, self-contained (no full-pipeline sourcing required).
#
# Faithful to the project figures:
#   Figure 1  <- R/fig3_marginal_effects.R
#   Figure 2  <- R/06_figures.R  (the fig5_mccv_performance block)
#
# RUN from the project root (same folder that holds cache/ and output/):
#   Rscript regen_fig1_fig2_highres.R
#
# INPUTS (already in your repo):
#   cache/imp_train.rds            (m = 100 imputed training datasets, mids)
#   cache/train.rds                (observed training data; n, ranges, prevalence)
#   cache/mccv_fold_results.rds    (500 MCCV folds: roc_auc, pr_auc, ...)
#   output/tables/marginal_OR.csv  (pooled OR + p-values per trait)
#
# OUTPUT (lands here):
#   output/figures/Figure_1_highres.png
#   output/figures/Figure_2_highres.png
#
# Raise DPI below for even more resolution (600 -> 900). Physical size is fixed,
# so higher dpi = crisper without changing layout. Set MAKE_TIFF <- TRUE to also
# write LZW-compressed TIFFs (some journals prefer TIFF for line art).
# =============================================================================

DPI       <- 600
MAKE_TIFF <- FALSE

suppressMessages({
  library(mice); library(ggplot2); library(dplyr)
  library(tidyr); library(purrr); library(stringr)
})

TRAIT_COLS <- c("Cv_un_sepal_w", "Cv_un_sepal_l", "Cv_un_petal_w", "Cv_un_petal_l",
                "Cv_un_labellum_l", "Cv_un_labellum_w", "Cv_un_column_l")
POS_CLASS  <- "Threatened"
COL_NT  <- "#009392"   # teal    -- OR < 1 (lower CV -> higher risk)
COL_T   <- "#CF597E"   # pink-red -- OR >= 1
COL_BAR <- "#39B185"   # neutral histogram fill

dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)

# Shared theme (base = strip labels shown, used by Figure 2).
rlt_theme <- theme(
  axis.title.x = element_text(colour = "grey20", size = 10, face = "bold"),
  axis.title.y = element_text(colour = "grey20", size = 10, face = "bold"),
  axis.text.x  = element_text(colour = "grey20", size = 9,  face = "bold"),
  axis.text.y  = element_text(colour = "grey20", size = 9,  face = "bold"),
  panel.border = element_blank(),
  panel.grid.major = element_blank(), panel.grid.minor = element_blank(),
  panel.background = element_blank(),
  axis.line.x = element_line(colour = "black", linewidth = 0.8),
  axis.line.y = element_line(colour = "black", linewidth = 0.8),
  strip.text = element_text(size = 9, face = "bold", colour = "grey20"),
  strip.background = element_blank(),
  legend.position = "none",
  plot.title = element_blank(), plot.subtitle = element_blank(),
  panel.spacing = unit(1.2, "lines"))

save_hi <- function(p, name, w, h) {
  ggsave(file.path("output/figures", paste0(name, ".png")),
         p, width = w, height = h, dpi = DPI)
  if (MAKE_TIFF)
    ggsave(file.path("output/figures", paste0(name, ".tiff")),
           p, width = w, height = h, dpi = DPI, compression = "lzw")
  message(">> saved output/figures/", name, ".png  (", w, "x", h, " in @ ", DPI, " dpi)")
}

# =============================================================================
# FIGURE 1 -- marginal logistic CV effects (7 panels, Table 3 order)
# =============================================================================
imp_train   <- readRDS("cache/imp_train.rds")
train       <- readRDS("cache/train.rds")
marginal_OR <- read.csv("output/tables/marginal_OR.csv")
n_imp <- imp_train$m

trait_labels <- setNames(
  str_to_title(str_replace_all(str_remove(TRAIT_COLS, "^Cv_un_"), "_", " ")),
  TRAIT_COLS)

obs_ranges <- setNames(lapply(TRAIT_COLS, function(tr) {
  v <- train[[tr]]; v <- v[is.finite(v)]
  list(min = min(v), max = max(v), n = length(v))
}), TRAIT_COLS)

N_GRID <- 200
pred_envelope <- map_dfr(TRAIT_COLS, function(tr) {
  gx  <- seq(obs_ranges[[tr]]$min, obs_ranges[[tr]]$max, length.out = N_GRID)
  gdf <- setNames(data.frame(x = gx), tr)
  pm  <- matrix(NA_real_, N_GRID, n_imp)
  for (i in seq_len(n_imp)) {
    di <- mice::complete(imp_train, i)
    di$riesgo_bin <- as.numeric(di$riesgo == POS_CLASS)
    fit <- tryCatch(glm(as.formula(paste("riesgo_bin ~", tr)),
                        data = di, family = binomial()),
                    error = function(e) NULL)
    if (!is.null(fit)) pm[, i] <- predict(fit, newdata = gdf, type = "response")
  }
  tibble(trait = tr, cv = gx,
         mean_pred = rowMeans(pm, na.rm = TRUE),
         lo_pred = apply(pm, 1, quantile, 0.025, na.rm = TRUE),
         hi_pred = apply(pm, 1, quantile, 0.975, na.rm = TRUE))
})

strip_ann <- marginal_OR |>
  filter(trait %in% TRAIT_COLS) |>
  mutate(direction = if_else(OR < 1, "↓", "↑"),
         sig_label = case_when(p.value < 0.001 ~ "***", p.value < 0.010 ~ "**",
                               p.value < 0.050 ~ "*",   p.value < 0.100 ~ "†",
                               TRUE ~ "NS"),
         n_obs = map_int(trait, ~ obs_ranges[[.x]]$n),
         trait_label = trait_labels[trait]) |>
  select(trait, trait_label, direction, OR, p.value, sig_label, n_obs)

table3_order <- c("Sepal W", "Petal L", "Labellum L", "Sepal L",
                  "Labellum W", "Petal W", "Column L")
ribbon_cols <- strip_ann |> mutate(col = if_else(OR < 1, COL_NT, COL_T)) |>
  select(trait_label, col)

pred_envelope <- pred_envelope |>
  left_join(strip_ann, by = "trait") |>
  left_join(ribbon_cols, by = "trait_label") |>
  mutate(trait_label = factor(trait_label, levels = table3_order))

inside_ann <- strip_ann |> left_join(ribbon_cols, by = "trait_label") |>
  mutate(trait_label = factor(trait_label, levels = table3_order),
         ann_text = sprintf("%s\nn = %d  |  %s  p = %.3f  [%s]",
                            trait_label, n_obs, direction, p.value, sig_label),
         x_pos = map_dbl(trait, ~ obs_ranges[[.x]]$min), y_pos = 0.97)

prevalence <- mean(train$riesgo == POS_CLASS)

fig1 <- ggplot(pred_envelope, aes(cv, mean_pred)) +
  geom_ribbon(aes(ymin = lo_pred, ymax = hi_pred, fill = col),
              alpha = 0.20, show.legend = FALSE) +
  geom_line(aes(color = col), linewidth = 1.0, show.legend = FALSE) +
  geom_hline(yintercept = prevalence, linetype = "dashed",
             color = "grey50", linewidth = 0.5) +
  geom_text(data = inside_ann, aes(x = x_pos, y = y_pos, label = ann_text),
            hjust = 0, vjust = 1, size = 2.9, lineheight = 1.25,
            fontface = "bold", color = "grey20", show.legend = FALSE) +
  facet_wrap(~ trait_label, scales = "free_x", ncol = 4, dir = "h") +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1),
                     limits = c(0, 1), breaks = c(0, .25, .5, .75, 1)) +
  scale_fill_identity() + scale_color_identity() +
  labs(x = "Coefficient of variation (CV)",
       y = "Predicted probability of being Threatened") +
  rlt_theme +
  theme(strip.text   = element_blank(),
        panel.border = element_rect(color = "grey85", fill = NA, linewidth = 0.4),
        axis.line.x  = element_blank(), axis.line.y = element_blank(),
        panel.spacing = unit(1.4, "lines"))

save_hi(fig1, "Figure_1_highres", w = 12, h = 8)

# =============================================================================
# FIGURE 2 -- MCCV performance distributions (A ROC AUC, B PR AUC)
# =============================================================================
fold <- readRDS("cache/mccv_fold_results.rds")
mean_roc <- mean(fold$roc_auc, na.rm = TRUE)
mean_pr  <- mean(fold$pr_auc,  na.rm = TRUE)
naive_base <- mean(train$riesgo == POS_CLASS)

d2 <- fold |> select(fold, roc_auc, pr_auc) |>
  pivot_longer(c(roc_auc, pr_auc), names_to = "metric", values_to = "value") |>
  mutate(metric = factor(metric, levels = c("roc_auc", "pr_auc")))

ref <- tibble(
  metric   = factor(c("roc_auc", "pr_auc"), levels = c("roc_auc", "pr_auc")),
  mean_val = c(mean_roc, mean_pr), chance = c(0.500, naive_base),
  mean_lab = c(sprintf("Mean = %.3f", mean_roc), sprintf("Mean = %.3f", mean_pr)),
  chance_lab = c("Chance (0.500)", sprintf("Naive baseline (%.3f)", naive_base)))

panel_labels <- c(roc_auc = "A   ROC AUC", pr_auc = "B   PR AUC")

fig2 <- ggplot(d2, aes(value)) +
  geom_histogram(bins = 30, fill = COL_BAR, color = "white", linewidth = 0.3) +
  geom_vline(data = ref, aes(xintercept = mean_val),
             linetype = "dashed", color = "grey20", linewidth = 0.9) +
  geom_vline(data = ref, aes(xintercept = chance), color = COL_T, linewidth = 0.9) +
  geom_text(data = ref, aes(x = mean_val, y = Inf, label = mean_lab),
            vjust = 1.5, hjust = -0.07, size = 3.0, color = "grey20", fontface = "bold") +
  geom_text(data = ref, aes(x = chance, y = Inf, label = chance_lab),
            vjust = 3.2, hjust = -0.07, size = 3.0, color = COL_T, fontface = "bold") +
  facet_wrap(~ metric, scales = "free", labeller = as_labeller(panel_labels)) +
  labs(x = "Metric value", y = "Number of folds") +
  rlt_theme

save_hi(fig2, "Figure_2_highres", w = 9, h = 4.5)

message("Done. Figures in output/figures/: Figure_1_highres.png, Figure_2_highres.png")
