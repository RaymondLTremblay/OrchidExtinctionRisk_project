# =============================================================================
# 06_figures.R  —  ALL MANUSCRIPT FIGURES
# =============================================================================
# Figures 1–6 for the Caribbean orchid CV / extinction risk manuscript.
# All figures use rlt_theme and a two-colour palette derived from the
# diverging palette: teal (#009392) = Not Threatened, pink-red (#CF597E) =
# Threatened. Neutral teal-green (#39B185) for single-colour elements.
#
# No plot titles or subtitles — all annotation is inside the figure or
# in the caption. Axis text size 9 bold, axis title size 10 bold.
#
# FIGURES PRODUCED (in manuscript order of first citation):
#   Fig 1  BIC-weighted variable inclusion probabilities (bar chart)
#   Fig 2  Marginal odds ratios — forest plot (log scale)
#   Fig 4  MCCV ROC AUC + PR AUC histograms (500 folds, two panels)
#   Fig 5  Permutation null distribution for mean ROC AUC
#   [Fig 5 = marginal effects curves — produced by fig3_marginal_effects.R]
#   [Threshold recall boxplot saved as supplementary, not numbered]
#
# INPUTS:
#   cache/mccv_fold_results.rds
#   cache/mccv_perm_auc.rds
#   cache/bic_variable_inclusion_full.csv
#   output/tables/marginal_OR.csv
#   cache/train.rds
#
# OUTPUTS: output/figures/fig[1-6]_*.png + .svg
# =============================================================================

source("R/00_config.R")

ensure_dirs()
FIG_DIR <- "output/figures"
dir.create(FIG_DIR, recursive = TRUE, showWarnings = FALSE)


# =============================================================================
# SHARED STYLE
# =============================================================================

# --- Palette -----------------------------------------------------------------
COL_NT   <- "#009392"   # Not Threatened — teal
COL_T    <- "#CF597E"   # Threatened     — pink-red
COL_BAR  <- "#39B185"   # Neutral single-colour fill
COL_NULL <- "grey70"    # Permutation null histogram

# --- rlt_theme ---------------------------------------------------------------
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
  strip.text        = ggplot2::element_text(size = 9, face = "bold",
                                             colour = "grey20"),
  strip.background  = ggplot2::element_blank(),
  legend.text       = ggplot2::element_text(size = 9, colour = "grey20"),
  legend.title      = ggplot2::element_text(size = 9, face = "bold",
                                             colour = "grey20"),
  legend.position   = "bottom",
  legend.background = ggplot2::element_blank(),
  plot.title        = ggplot2::element_blank(),
  plot.subtitle     = ggplot2::element_blank(),
  panel.spacing     = ggplot2::unit(1.2, "lines")
)

# --- Helper: save PNG + SVG --------------------------------------------------
save_fig <- function(p, name, width = 7, height = 5) {
  ggplot2::ggsave(file.path(FIG_DIR, paste0(name, ".png")),
                  p, width = width, height = height, dpi = 300)
  ggplot2::ggsave(file.path(FIG_DIR, paste0(name, ".svg")),
                  p, width = width, height = height)
  message(">> Saved: ", name)
}

# --- Trait labels ------------------------------------------------------------
trait_labels <- setNames(
  stringr::str_to_title(
    stringr::str_replace_all(
      stringr::str_remove(TRAIT_COLS, "^Cv_un_"), "_", " ")),
  TRAIT_COLS
)


# =============================================================================
# LOAD INPUTS
# =============================================================================
section("Loading inputs")

fold_metrics <- cache_read("mccv_fold_results.rds")
perm_nulls   <- cache_read("mccv_perm_auc.rds")
incl_full    <- readr::read_csv(cache_path("bic_variable_inclusion_full.csv"),
                                show_col_types = FALSE)
marginal_OR  <- readr::read_csv("output/tables/marginal_OR.csv",
                                show_col_types = FALSE)
train        <- readRDS(PATH_TRAIN)

stopifnot(
  "mccv_fold_results.rds not found — run 05b_mccv_evaluation.R first" =
    !is.null(fold_metrics),
  "mccv_perm_auc.rds not found — run 05b_mccv_evaluation.R first" =
    !is.null(perm_nulls)
)


# =============================================================================
# FIGURE 1 — MCCV performance distributions
# =============================================================================
section("Figure 5: MCCV performance histograms")

mean_roc   <- mean(fold_metrics$roc_auc, na.rm = TRUE)
mean_pr    <- mean(fold_metrics$pr_auc,  na.rm = TRUE)
naive_base <- mean(train$riesgo == POS_CLASS)

panel_labels <- c(roc_auc = "A   ROC AUC", pr_auc = "B   PR AUC")

fig1_data <- fold_metrics |>
  dplyr::select(fold, roc_auc, pr_auc) |>
  tidyr::pivot_longer(c(roc_auc, pr_auc),
                      names_to  = "metric",
                      values_to = "value") |>
  dplyr::mutate(metric = factor(metric, levels = c("roc_auc", "pr_auc")))

ref_lines <- tibble::tibble(
  metric     = factor(c("roc_auc", "pr_auc"),
                      levels = c("roc_auc", "pr_auc")),
  mean_val   = c(mean_roc,  mean_pr),
  chance     = c(0.500,     naive_base),
  mean_lab   = c(sprintf("Mean = %.3f", mean_roc),
                 sprintf("Mean = %.3f", mean_pr)),
  chance_lab = c("Chance (0.500)",
                 sprintf("Naive baseline (%.3f)", naive_base))
)

fig1 <- ggplot2::ggplot(fig1_data, ggplot2::aes(x = value)) +
  ggplot2::geom_histogram(bins = 30, fill = COL_BAR,
                          color = "white", linewidth = 0.3) +
  ggplot2::geom_vline(
    data = ref_lines,
    ggplot2::aes(xintercept = mean_val),
    linetype = "dashed", color = "grey20", linewidth = 0.9
  ) +
  ggplot2::geom_vline(
    data = ref_lines,
    ggplot2::aes(xintercept = chance),
    color = COL_T, linewidth = 0.9
  ) +
  ggplot2::geom_text(
    data = ref_lines,
    ggplot2::aes(x = mean_val, y = Inf, label = mean_lab),
    vjust = 1.5, hjust = -0.07, size = 3.0,
    color = "grey20", fontface = "bold"
  ) +
  ggplot2::geom_text(
    data = ref_lines,
    ggplot2::aes(x = chance, y = Inf, label = chance_lab),
    vjust = 3.2, hjust = -0.07, size = 3.0,
    color = COL_T, fontface = "bold"
  ) +
  ggplot2::facet_wrap(~ metric, scales = "free",
                      labeller = ggplot2::as_labeller(panel_labels)) +
  ggplot2::labs(x = "Metric value", y = "Number of folds") +
  rlt_theme

save_fig(fig1, "fig5_mccv_performance", width = 9, height = 4.5)


# =============================================================================
# FIGURE 2 — Permutation null distribution
# =============================================================================
section("Figure 4: Permutation null distribution")

obs_auc <- mean_roc
perm_p  <- mean(perm_nulls >= obs_auc)
null_df <- tibble::tibble(auc = perm_nulls)

fig2 <- ggplot2::ggplot(null_df, ggplot2::aes(x = auc)) +
  ggplot2::geom_histogram(bins = 40, fill = COL_NULL,
                          color = "white", linewidth = 0.3) +
  ggplot2::geom_vline(xintercept = obs_auc,
                      color = COL_T, linewidth = 1.1) +
  ggplot2::annotate(
    "text",
    x = obs_auc + 0.002, y = Inf,
    label = sprintf("Observed AUC = %.3f\np = %.3f", obs_auc, perm_p),
    vjust = 1.5, hjust = 0, size = 3.2,
    color = COL_T, fontface = "bold"
  ) +
  ggplot2::annotate(
    "text",
    x = mean(perm_nulls) - 0.002, y = Inf,
    label = sprintf("Null mean = %.3f\nSD = %.3f",
                    mean(perm_nulls), sd(perm_nulls)),
    vjust = 1.5, hjust = 1, size = 3.0, color = "grey30"
  ) +
  ggplot2::labs(x = "Permuted mean ROC AUC", y = "Count") +
  rlt_theme

save_fig(fig2, "fig4_permutation_null", width = 7, height = 5)


# =============================================================================
# FIGURE 3 — BIC-weighted variable inclusion probabilities
# =============================================================================
section("Figure 1: Variable inclusion probabilities")

uniform_w <- 1 / length(TRAIT_COLS)

incl_plot <- incl_full |>
  dplyr::mutate(
    label     = dplyr::recode(variable, !!!trait_labels),
    label     = forcats::fct_reorder(label, inclusion_wBIC),
    highlight = inclusion_wBIC >= uniform_w
  )

fig3 <- ggplot2::ggplot(incl_plot,
         ggplot2::aes(x = inclusion_wBIC, y = label, fill = highlight)) +
  ggplot2::geom_col(width = 0.65, show.legend = FALSE) +
  ggplot2::geom_vline(xintercept = uniform_w,
                      linetype = "dashed", color = "grey40",
                      linewidth = 0.7) +
  ggplot2::geom_text(
    ggplot2::aes(label = sprintf("%.3f", inclusion_wBIC)),
    hjust = -0.15, size = 3.2, color = "grey20", fontface = "bold"
  ) +
  ggplot2::annotate(
    "text",
    x = uniform_w + 0.005, y = 0.55,
    label = sprintf("Uniform\nw = %.2f", uniform_w),
    hjust = 0, size = 2.9, color = "grey40"
  ) +
  ggplot2::scale_fill_manual(
    values = c("FALSE" = "grey75", "TRUE" = COL_BAR)
  ) +
  ggplot2::scale_x_continuous(
    expand = ggplot2::expansion(mult = c(0, 0.20))
  ) +
  ggplot2::labs(
    x = expression(paste("Summed BIC weight (", w[BIC], ")")),
    y = NULL
  ) +
  rlt_theme +
  ggplot2::theme(axis.line.y = ggplot2::element_blank())

save_fig(fig3, "fig1_variable_inclusion", width = 7, height = 4.5)


# =============================================================================
# FIGURE 4 — Marginal odds ratios (forest plot, log scale)
# =============================================================================
section("Figure 2: Marginal odds ratios")

or_plot <- marginal_OR |>
  dplyr::filter(!is.na(OR)) |>
  dplyr::mutate(
    label     = dplyr::recode(trait, !!!trait_labels),
    label     = forcats::fct_reorder(label, OR),
    direction = dplyr::if_else(
      OR < 1,
      "Lower CV \u2192 higher risk (OR < 1)",
      "Higher CV \u2192 higher risk (OR \u2265 1)"
    )
  )

fig4 <- ggplot2::ggplot(or_plot,
         ggplot2::aes(x = OR, xmin = OR_lower, xmax = OR_upper,
                      y = label, color = direction)) +
  ggplot2::geom_vline(xintercept = 1, linetype = "dashed",
                      color = "grey50", linewidth = 0.8) +
  ggplot2::geom_errorbarh(height = 0.22, linewidth = 0.8) +
  ggplot2::geom_point(size = 3.5) +
  ggplot2::scale_x_log10(
    breaks = c(0.1, 0.25, 0.5, 1, 2, 4),
    labels = c("0.1", "0.25", "0.5", "1", "2", "4")
  ) +
  ggplot2::scale_color_manual(
    values = c(
      "Lower CV \u2192 higher risk (OR < 1)"      = COL_NT,
      "Higher CV \u2192 higher risk (OR \u2265 1)" = COL_T
    )
  ) +
  ggplot2::labs(x = "Odds ratio (log scale)", y = NULL, color = NULL) +
  rlt_theme +
  ggplot2::theme(axis.line.y = ggplot2::element_blank())

save_fig(fig4, "fig2_marginal_OR", width = 8, height = 5)


# =============================================================================
# FIGURE 5 — CV distributions by conservation status
# =============================================================================
section("Supplementary: CV distributions by conservation status (not in main figures)")

obs_long <- train |>
  tidyr::pivot_longer(
    cols      = dplyr::all_of(TRAIT_COLS),
    names_to  = "trait",
    values_to = "CV"
  ) |>
  dplyr::filter(!is.na(CV)) |>
  dplyr::mutate(
    trait_label = dplyr::recode(trait, !!!trait_labels),
    trait_label = forcats::fct_reorder(trait_label, CV,
                                       .fun = median, .desc = TRUE),
    status_lab  = dplyr::recode(
      riesgo,
      Not_Threatened = "Not Threatened",
      Threatened     = "Threatened"
    ),
    status_lab = forcats::fct_relevel(status_lab,
                                      "Not Threatened", "Threatened")
  )

status_colors <- c("Not Threatened" = COL_NT, "Threatened" = COL_T)

fig5 <- ggplot2::ggplot(obs_long,
         ggplot2::aes(x = status_lab, y = CV,
                      fill = status_lab, color = status_lab)) +
  ggplot2::geom_violin(alpha = 0.30, trim = TRUE,
                       color = NA, scale = "width") +
  ggplot2::geom_jitter(width = 0.15, alpha = 0.35, size = 0.8,
                       show.legend = FALSE) +
  ggplot2::stat_summary(fun = median, geom = "crossbar",
                        width = 0.45, linewidth = 0.75,
                        color = "grey20", fill = NA,
                        show.legend = FALSE) +
  ggplot2::facet_wrap(~ trait_label, scales = "free_y", ncol = 4) +
  ggplot2::scale_fill_manual(values  = status_colors) +
  ggplot2::scale_color_manual(values = status_colors) +
  ggplot2::labs(
    x = NULL, y = "Coefficient of variation (unbiased)",
    fill = NULL, color = NULL
  ) +
  rlt_theme +
  ggplot2::theme(
    axis.text.x = ggplot2::element_text(size = 8, face = "bold",
                                         colour = "grey20")
  )

save_fig(fig5, "supp_CV_distributions", width = 12, height = 6)


# =============================================================================
# FIGURE 6 — Threshold-rule recall distributions
# =============================================================================
section("Supplementary: Threshold recall distributions (not in main figures)")

recall_long <- fold_metrics |>
  dplyr::select(fold,
                "Youden\u2019s J"      = recall_youden,
                "PR max-F1"            = recall_pr,
                "Cost-sensitive (5:1)" = recall_cost) |>
  tidyr::pivot_longer(-fold,
                      names_to  = "rule",
                      values_to = "recall") |>
  dplyr::mutate(
    rule = factor(rule,
                  levels = c("Youden\u2019s J",
                             "PR max-F1",
                             "Cost-sensitive (5:1)"))
  )

recall_ann <- recall_long |>
  dplyr::group_by(rule) |>
  dplyr::summarise(
    m  = mean(recall, na.rm = TRUE),
    sd = sd(recall,   na.rm = TRUE),
    .groups = "drop"
  ) |>
  dplyr::mutate(lab = sprintf("Mean = %.3f\nSD = %.3f", m, sd))

fig6 <- ggplot2::ggplot(recall_long,
         ggplot2::aes(x = rule, y = recall, fill = rule)) +
  ggplot2::geom_hline(yintercept = 1, linetype = "dashed",
                      color = "grey50", linewidth = 0.7) +
  ggplot2::geom_boxplot(alpha = 0.55, outlier.size = 0.8,
                        outlier.alpha = 0.4, width = 0.5,
                        show.legend = FALSE) +
  ggplot2::geom_text(
    data = recall_ann,
    ggplot2::aes(x = rule, y = -Inf, label = lab),
    vjust = -0.25, size = 3.0, color = "grey30",
    fontface = "bold", inherit.aes = FALSE
  ) +
  ggplot2::scale_fill_manual(
    values = c(
      "Youden\u2019s J"      = "grey75",
      "PR max-F1"            = COL_BAR,
      "Cost-sensitive (5:1)" = COL_NT
    )
  ) +
  ggplot2::scale_y_continuous(
    limits = c(NA, 1.05),
    breaks = seq(0, 1, 0.2)
  ) +
  ggplot2::labs(
    x = NULL,
    y = "Recall (sensitivity for Threatened class)"
  ) +
  rlt_theme

save_fig(fig6, "supp_threshold_recall", width = 7, height = 5.5)


message("\n>> 06_figures.R complete.")
message(">> All figures saved to: ", FIG_DIR)
