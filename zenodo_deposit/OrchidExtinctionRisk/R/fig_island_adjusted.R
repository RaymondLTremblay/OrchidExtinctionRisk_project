# =============================================================================
# fig_island_adjusted.R
# =============================================================================
# Island-adjusted marginal logistic effects for all 7 focal floral CV traits.
# Companion to fig3_marginal_effects.R (Figure 1): same 7-panel layout, theme,
# observed CV ranges and MI envelope, but each panel now shows TWO curves from
# an additive model  riesgo ~ CV + single_island :
#   - Single-island endemic  (single_island = 1)   pink-red  #CF597E
#   - Widespread (>= 2 islands / mainland, = 0)     teal      #009392
#
# This visualises the Reviewer-2 R2-M04 result (Table S8): single-island
# endemism shifts baseline risk upward, while the CV slope is preserved within
# each group (the additive model shares the slope; it is NOT an interaction).
#
# NOTE on fitting: as in fig3, curves are UNWEIGHTED predicted probabilities so
# the y-axis is an honest P(Threatened). The Table S8 odds ratios use the
# class-weighted, standardised model in 16_covariate_island.R; the additive
# structure (CV + single_island) is identical. A CV x island INTERACTION is a
# separate, underpowered question (open item R03/M01) and is deliberately not
# fitted here.
#
# INPUTS:
#   cache/imp_train.rds                              — mids (m = 100)
#   cache/train.rds                                  — observed training data (+ species)
#   ackerman_distribution/island_covariate.csv       — species, single_island
#
# OUTPUT:
#   output/figures/fig_island_adjusted.png / .svg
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
# SHARED STYLE (mirrors fig3_marginal_effects.R)
# =============================================================================

COL_WIDE <- "#009392"   # Widespread (>= 2 islands / mainland) — teal
COL_END  <- "#CF597E"   # Single-island endemic                — pink-red

GRP_LEVELS <- c("Single-island endemic", "Widespread (≥2 islands)")
GRP_COLS   <- setNames(c(COL_END, COL_WIDE), GRP_LEVELS)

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
  legend.position   = "top",
  legend.title      = ggplot2::element_blank(),
  legend.text       = ggplot2::element_text(colour = "grey20", size = 10,
                                             face = "bold"),
  plot.title        = ggplot2::element_blank(),
  plot.subtitle     = ggplot2::element_blank(),
  panel.spacing     = ggplot2::unit(1.4, "lines")
)


# =============================================================================
# LOAD INPUTS
# =============================================================================
section("Loading inputs")

imp_train <- readRDS(PATH_IMP_TRAIN)
train     <- readRDS(PATH_TRAIN)
stopifnot("species" %in% names(train))

n_imp <- imp_train$m
message("Imputations available: ", n_imp)

# --- island covariate, aligned to training rows by species (as in 16_*) -------
cov_path <- if (file.exists("ackerman_distribution/island_covariate.csv"))
  "ackerman_distribution/island_covariate.csv" else
  "ackerman_distribution/island_covariate_DRAFT.csv"
message(">> Island covariate: ", cov_path)
cov <- readr::read_csv(cov_path, show_col_types = FALSE) |>
  dplyr::select(species, single_island) |>
  dplyr::distinct(species, .keep_all = TRUE)

island_vec <- cov$single_island[match(train$species, cov$species)]  # NA if unmatched
keep <- !is.na(island_vec)
message(">> Train species with island covariate: ", sum(keep), " / ", length(keep))

# Trait labels: strip prefix, title-case (matches fig3)
trait_labels <- setNames(
  str_to_title(str_replace_all(str_remove(TRAIT_COLS, "^Cv_un_"), "_", " ")),
  TRAIT_COLS
)


# =============================================================================
# BUILD PREDICTION GRIDS  (per trait x island group, MI envelope)
# =============================================================================
section("Fitting additive CV + island models across imputations")

obs_ranges <- map(TRAIT_COLS, function(tr) {
  vals <- train[[tr]][keep]
  vals <- vals[is.finite(vals)]
  list(min = min(vals), max = max(vals), n = length(vals))
}) |> setNames(TRAIT_COLS)

N_GRID <- 200

pred_envelope <- map_dfr(TRAIT_COLS, function(tr) {

  grid_x <- seq(obs_ranges[[tr]]$min, obs_ranges[[tr]]$max, length.out = N_GRID)

  # newdata for each island group
  grid_end  <- setNames(data.frame(x = grid_x, single_island = 1L), c(tr, "single_island"))
  grid_wide <- setNames(data.frame(x = grid_x, single_island = 0L), c(tr, "single_island"))

  pred_end  <- matrix(NA_real_, nrow = N_GRID, ncol = n_imp)
  pred_wide <- matrix(NA_real_, nrow = N_GRID, ncol = n_imp)

  for (i in seq_len(n_imp)) {
    imp_i <- mice::complete(imp_train, action = i)
    imp_i$single_island <- island_vec
    imp_i <- imp_i[keep, , drop = FALSE]
    imp_i$riesgo_bin <- as.numeric(imp_i$riesgo == POS_CLASS)

    fit <- tryCatch(
      glm(as.formula(paste("riesgo_bin ~", tr, "+ single_island")),
          data = imp_i, family = binomial()),
      error = function(e) NULL
    )
    if (!is.null(fit)) {
      pred_end[, i]  <- predict(fit, newdata = grid_end,  type = "response")
      pred_wide[, i] <- predict(fit, newdata = grid_wide, type = "response")
    }
  }

  bind_rows(
    tibble(trait = tr, group = GRP_LEVELS[1], cv = grid_x,
           mean_pred = rowMeans(pred_end, na.rm = TRUE),
           lo_pred = apply(pred_end, 1, quantile, 0.025, na.rm = TRUE),
           hi_pred = apply(pred_end, 1, quantile, 0.975, na.rm = TRUE)),
    tibble(trait = tr, group = GRP_LEVELS[2], cv = grid_x,
           mean_pred = rowMeans(pred_wide, na.rm = TRUE),
           lo_pred = apply(pred_wide, 1, quantile, 0.025, na.rm = TRUE),
           hi_pred = apply(pred_wide, 1, quantile, 0.975, na.rm = TRUE))
  )
})


# =============================================================================
# ANNOTATIONS AND ORDERING  (Table 3 reading order, as in fig3)
# =============================================================================

# per-trait per-group observed n (finite trait value, complete-case on island)
grp_n <- map_dfr(TRAIT_COLS, function(tr) {
  ok <- keep & is.finite(train[[tr]])
  tibble(trait = tr,
         n_end  = sum(ok & island_vec == 1, na.rm = TRUE),
         n_wide = sum(ok & island_vec == 0, na.rm = TRUE))
})

table3_order <- c("Sepal W", "Petal L", "Labellum L", "Sepal L",
                  "Labellum W", "Petal W", "Column L")

message("Actual trait_labels: ", paste(trait_labels, collapse = " | "))
unmatched <- setdiff(table3_order, trait_labels)
if (length(unmatched) > 0)
  stop("table3_order mismatch: ", paste(unmatched, collapse = ", "))

pred_envelope <- pred_envelope |>
  mutate(trait_label = factor(trait_labels[trait], levels = table3_order),
         group       = factor(group, levels = GRP_LEVELS))

inside_ann <- grp_n |>
  mutate(
    trait_label = factor(trait_labels[trait], levels = table3_order),
    ann_text    = sprintf("%s\nendemic n = %d  |  widespread n = %d",
                          trait_labels[trait], n_end, n_wide),
    x_pos = map_dbl(trait, ~ obs_ranges[[.x]]$min),
    y_pos = 0.97
  )


# =============================================================================
# PLOT
# =============================================================================
section("Building figure")

prevalence <- mean(train$riesgo[keep] == POS_CLASS)

fig_island <- ggplot(pred_envelope, aes(x = cv, y = mean_pred,
                                        colour = group, fill = group)) +
  geom_ribbon(aes(ymin = lo_pred, ymax = hi_pred),
              alpha = 0.15, colour = NA) +
  geom_line(linewidth = 1.0) +
  geom_hline(yintercept = prevalence,
             linetype = "dashed", colour = "grey50", linewidth = 0.5) +
  geom_text(
    data = inside_ann, inherit.aes = FALSE,
    aes(x = x_pos, y = y_pos, label = ann_text),
    hjust = 0, vjust = 1, size = 2.8, lineheight = 1.25,
    fontface = "bold", colour = "grey20"
  ) +
  facet_wrap(~ trait_label, scales = "free_x", ncol = 4, dir = "h") +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1),
                     limits = c(0, 1), breaks = c(0, 0.25, 0.50, 0.75, 1.00)) +
  scale_colour_manual(values = GRP_COLS) +
  scale_fill_manual(values = GRP_COLS) +
  labs(x = "Coefficient of variation (CV)",
       y = "Predicted probability of being Threatened") +
  rlt_theme +
  theme(panel.border = element_rect(colour = "grey85", fill = NA, linewidth = 0.4),
        axis.line.x = element_blank(), axis.line.y = element_blank())


# =============================================================================
# SAVE
# =============================================================================
ggsave("output/figures/fig_island_adjusted.png",
       fig_island, width = 12, height = 8, dpi = 300)
ggsave("output/figures/fig_island_adjusted.svg",
       fig_island, width = 12, height = 8)

message(">> Saved: output/figures/fig_island_adjusted.png / .svg")
message(">> fig_island_adjusted.R complete.")
