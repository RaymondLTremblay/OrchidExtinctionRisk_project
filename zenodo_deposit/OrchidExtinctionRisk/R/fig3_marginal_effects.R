# =============================================================================
# fig3_marginal_effects.R
# =============================================================================
# Marginal logistic effects for all 7 focal floral CV traits.
# One panel per trait, arranged in Table 3 reading order (left-to-right,
# top-to-bottom by OR: Sepal W, Petal L, Labellum L, Sepal L,
#                       Labellum W, Petal W, Column L).
#
# Each panel shows:
#   - Mean predicted probability of Threatened vs CV (line)
#   - 95% MI envelope across m = 100 imputations (ribbon)
#   - Dashed horizontal line = class prevalence (naive baseline)
#   - Inside-panel annotation: trait name, n observed, direction, p-value
#
# Colour: teal (#009392) for OR < 1 (lower CV → higher risk)
#         pink-red (#CF597E) for OR ≥ 1 (higher CV → higher risk)
# Style: rlt_theme — no gridlines, solid axis lines, bold grey20 text
# No plot title or subtitle.
#
# INPUTS:
#   cache/imp_train.rds             — mids object (m = 100 imputed datasets)
#   cache/train.rds                 — observed training data (for ranges/n)
#   output/tables/marginal_OR.csv   — pooled p-values from 04_inference.R
#
# OUTPUT:
#   output/figures/fig3_marginal_effects.png / .svg
# =============================================================================

source("R/00_config.R")

ensure_dirs()
dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)

library(mice)
library(dplyr)
library(tidyr)
library(purrr)
library(ggplot2)
library(stringr)


# =============================================================================
# SHARED STYLE (mirrors 06_figures.R)
# =============================================================================

COL_NT  <- "#009392"   # Not Threatened — teal
COL_T   <- "#CF597E"   # Threatened     — pink-red

rlt_theme <- ggplot2::theme(
  axis.title.x      = ggplot2::element_text(colour = "grey20", size = 10,
                                             face = "bold"),
  axis.title.y      = ggplot2::element_text(colour = "grey20", size = 10,
                                             face = "bold"),
  axis.text.x       = ggplot2::element_text(colour = "grey20", size = 9,
                                             face = "bold"),
  axis.text.y       = ggplot2::element_text(colour = "grey20", size = 9,
                                             face = "bold"),
  panel.border      = ggplot2::element_blank(),
  panel.grid.major  = ggplot2::element_blank(),
  panel.grid.minor  = ggplot2::element_blank(),
  panel.background  = ggplot2::element_blank(),
  axis.line.x       = ggplot2::element_line(colour = "black", linewidth = 0.8),
  axis.line.y       = ggplot2::element_line(colour = "black", linewidth = 0.8),
  strip.text        = ggplot2::element_blank(),
  strip.background  = ggplot2::element_blank(),
  legend.position   = "none",
  plot.title        = ggplot2::element_blank(),
  plot.subtitle     = ggplot2::element_blank(),
  panel.spacing     = ggplot2::unit(1.4, "lines")
)


# =============================================================================
# LOAD INPUTS
# =============================================================================
section("Loading inputs")

imp_train   <- readRDS(PATH_IMP_TRAIN)
train       <- readRDS(PATH_TRAIN)
marginal_OR <- readr::read_csv("output/tables/marginal_OR.csv",
                                show_col_types = FALSE)

n_imp <- imp_train$m
message("Imputations available: ", n_imp)

# Trait labels: strip prefix, title-case
trait_labels <- setNames(
  str_to_title(str_replace_all(str_remove(TRAIT_COLS, "^Cv_un_"), "_", " ")),
  TRAIT_COLS
)


# =============================================================================
# BUILD PREDICTION GRIDS
# For each trait: 200-point sequence across the observed (non-imputed) range.
# =============================================================================
section("Building prediction grids and fitting marginal models")

obs_ranges <- map(TRAIT_COLS, function(tr) {
  vals <- train[[tr]]
  vals <- vals[is.finite(vals)]
  list(min = min(vals), max = max(vals), n = length(vals))
}) |> setNames(TRAIT_COLS)

N_GRID <- 200

pred_envelope <- map_dfr(TRAIT_COLS, function(tr) {

  grid_x  <- seq(obs_ranges[[tr]]$min, obs_ranges[[tr]]$max,
                 length.out = N_GRID)
  grid_df <- setNames(data.frame(x = grid_x), tr)

  pred_mat <- matrix(NA_real_, nrow = N_GRID, ncol = n_imp)

  for (i in seq_len(n_imp)) {
    imp_i <- mice::complete(imp_train, action = i) |>
      mutate(riesgo_bin = as.numeric(riesgo == POS_CLASS))

    fit <- tryCatch(
      glm(as.formula(paste("riesgo_bin ~", tr)),
          data = imp_i, family = binomial()),
      error = function(e) NULL
    )
    if (!is.null(fit))
      pred_mat[, i] <- predict(fit, newdata = grid_df, type = "response")
  }

  tibble(
    trait     = tr,
    cv        = grid_x,
    mean_pred = rowMeans(pred_mat, na.rm = TRUE),
    lo_pred   = apply(pred_mat, 1, quantile, probs = 0.025, na.rm = TRUE),
    hi_pred   = apply(pred_mat, 1, quantile, probs = 0.975, na.rm = TRUE)
  )
})


# =============================================================================
# ANNOTATIONS AND ORDERING
# =============================================================================

strip_ann <- marginal_OR |>
  filter(trait %in% TRAIT_COLS) |>
  mutate(
    direction   = if_else(OR < 1, "\u2193", "\u2191"),
    sig_label   = case_when(
      p.value < 0.001 ~ "***",
      p.value < 0.010 ~ "**",
      p.value < 0.050 ~ "*",
      p.value < 0.100 ~ "\u2020",
      TRUE            ~ "NS"
    ),
    n_obs       = map_int(trait, ~ obs_ranges[[.x]]$n),
    trait_label = trait_labels[trait]
  ) |>
  select(trait, trait_label, direction, OR, p.value, sig_label, n_obs)

# Table 3 reading order (left-to-right, top-to-bottom by OR)
table3_order <- c("Sepal W", "Petal L", "Labellum L", "Sepal L",
                  "Labellum W", "Petal W", "Column L")

# Diagnostic check
message("Actual trait_labels: ", paste(trait_labels, collapse = " | "))
message("table3_order:        ", paste(table3_order, collapse = " | "))
unmatched <- setdiff(table3_order, trait_labels)
if (length(unmatched) > 0)
  stop("table3_order mismatch: ", paste(unmatched, collapse = ", "),
       "\nAdjust table3_order to match printed labels above.")

# Colour by direction
ribbon_cols <- strip_ann |>
  mutate(col = if_else(OR < 1, COL_NT, COL_T)) |>
  select(trait_label, col)

# Join everything and force factor order LAST (after all joins)
pred_envelope <- pred_envelope |>
  left_join(strip_ann,   by = "trait") |>
  left_join(ribbon_cols, by = "trait_label") |>
  mutate(trait_label = factor(trait_label, levels = table3_order))

# Inside-panel annotation: top-left corner of each facet
inside_ann <- strip_ann |>
  left_join(ribbon_cols, by = "trait_label") |>
  mutate(
    trait_label = factor(trait_label, levels = table3_order),
    ann_text    = sprintf(
      "%s\nn = %d  |  %s  p = %.3f  [%s]",
      trait_label, n_obs, direction, p.value, sig_label
    ),
    x_pos = map_dbl(trait, ~ obs_ranges[[.x]]$min),
    y_pos = 0.97
  )


# =============================================================================
# PLOT
# =============================================================================
section("Building figure")

prevalence <- mean(train$riesgo == POS_CLASS)

fig_marginal <- ggplot(pred_envelope, aes(x = cv, y = mean_pred)) +
  # MI uncertainty ribbon
  geom_ribbon(aes(ymin = lo_pred, ymax = hi_pred, fill = col),
              alpha = 0.20, show.legend = FALSE) +
  # Mean predicted probability line
  geom_line(aes(color = col), linewidth = 1.0, show.legend = FALSE) +
  # Prevalence reference line
  geom_hline(yintercept = prevalence,
             linetype = "dashed", color = "grey50", linewidth = 0.5) +
  # Inside-panel annotation
  geom_text(
    data     = inside_ann,
    aes(x = x_pos, y = y_pos, label = ann_text),
    hjust    = 0, vjust = 1,
    size     = 2.9, lineheight = 1.25,
    fontface = "bold", color = "grey20",
    show.legend = FALSE
  ) +
  facet_wrap(~ trait_label, scales = "free_x", ncol = 4, dir = "h") +
  scale_y_continuous(
    labels = scales::percent_format(accuracy = 1),
    limits = c(0, 1),
    breaks = c(0, 0.25, 0.50, 0.75, 1.00)
  ) +
  scale_fill_identity() +
  scale_color_identity() +
  labs(
    x = "Coefficient of variation (CV)",
    y = "Predicted probability of being Threatened"
  ) +
  rlt_theme +
  # Thin border around each panel to separate unlabelled facets
  theme(
    panel.border = element_rect(color = "grey85", fill = NA, linewidth = 0.4),
    axis.line.x  = element_blank(),
    axis.line.y  = element_blank()
  )


# =============================================================================
# SAVE
# =============================================================================
ggsave("output/figures/fig3_marginal_effects.png",
       fig_marginal, width = 12, height = 8, dpi = 300)
ggsave("output/figures/fig3_marginal_effects.svg",
       fig_marginal, width = 12, height = 8)

message(">> Saved: output/figures/fig3_marginal_effects.png / .svg")
message(">> fig3_marginal_effects.R complete.")
