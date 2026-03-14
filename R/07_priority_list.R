# =============================================================================
# 07_priority_list.R
# =============================================================================
# PURPOSE: Generate a conservation priority list for Caribbean orchid species
#          that currently lack an IUCN assessment (riesgo == "Other/Blank").
#
# APPROACH:
#   1. Extract unassessed Caribbean species from the raw filled dataset
#   2. Impute missing CV trait values by combining training data + unassessed
#      species and running mice() with the same settings as the pipeline.
#      Rows are tagged with a .split column so new species can be reliably
#      extracted after imputation regardless of row count.
#   3. Apply the BIC-averaged model to predict P(Threatened) for each species
#   4. Average predictions across imputations
#   5. Rank by predicted P(Threatened) and add a data quality score
#
# PRIORITY TIERS:
#   High   -- predicted P(Threatened) >= 0.60
#   Medium -- predicted P(Threatened) >= 0.40
#   Low    -- predicted P(Threatened) <  0.40
#
# INPUTS:  data/raw/Orchid_list_FINAL_filled.csv
#          cache/imp_train.rds
#          cache/model_selection_BIC_top4.csv
#          cache/train.rds
#
# OUTPUTS: output/tables/priority_list.csv
#          output/tables/priority_list_high.csv
#          output/figures/fig7_priority_distribution.png/.svg
#          output/tables/orchid_results_compiled.xlsx  (new sheet appended)
# =============================================================================

source("R/00_config.R")

ensure_dirs()
dir.create("output/tables",  recursive = TRUE, showWarnings = FALSE)
dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)

message("\n===== 07_priority_list.R =====")


# -----------------------------------------------------------------------------
# SECTION 1: Extract unassessed Caribbean species
# -----------------------------------------------------------------------------
section("Loading unassessed Caribbean species")

raw <- readr::read_csv(PATH_RAW_DATA, show_col_types = FALSE)

unassessed <- raw |>
  dplyr::filter(location == "Caribbean", riesgo == "Other/Blank") |>
  dplyr::select(genero, especie, species_full,
                dplyr::all_of(TRAIT_COLS)) |>
  dplyr::mutate(
    n_traits_total    = length(TRAIT_COLS),
    n_traits_observed = rowSums(!is.na(dplyr::across(dplyr::all_of(TRAIT_COLS)))),
    pct_observed      = round(100 * n_traits_observed / n_traits_total, 1)
  )

message("Unassessed Caribbean species: ", nrow(unassessed))
message("Trait completeness:")
print(summary(unassessed$pct_observed))

no_data  <- unassessed |> dplyr::filter(n_traits_observed == 0)
has_data <- unassessed |> dplyr::filter(n_traits_observed  > 0)

message("  With at least 1 trait: ", nrow(has_data))
message("  With no trait data:    ", nrow(no_data))


# -----------------------------------------------------------------------------
# SECTION 2: Impute missing traits
#
# KEY FIX: tag each row with .split = "train" or "new" BEFORE binding.
# After imputation, extract new-species rows using the tag, not row position.
# This is robust to any differences in train set size between pipeline runs.
# -----------------------------------------------------------------------------
section("Imputing missing traits")

train_raw <- readRDS(PATH_TRAIN) |>
  dplyr::mutate(
    riesgo = as.character(riesgo),
    .split = "train"
  )

new_data <- has_data |>
  dplyr::select(dplyr::all_of(TRAIT_COLS)) |>
  dplyr::mutate(
    riesgo = NA_character_,
    .split = "new"
  )

# Combine — .split column identifies origin after imputation
combined <- dplyr::bind_rows(train_raw, new_data)

message("Combined dataset: ", nrow(combined), " rows  (",
        nrow(train_raw), " train + ", nrow(new_data), " new)")

# Run mice — same settings as pipeline, .split is kept as a passive variable
set.seed(SEED)
imp_combined <- mice::mice(
  dplyr::select(combined, -.split),   # mice doesn't need the tag
  m         = imp_train$m,
  method    = IMPUTE_METHOD,
  maxit     = MAXIT_MICE,
  seed      = SEED,
  printFlag = FALSE
)

# Restore the .split tag to each completed dataset via the original row order
split_tag <- combined$.split
message("Imputation complete.")


# -----------------------------------------------------------------------------
# SECTION 3: Load BIC top models and weight factory
# -----------------------------------------------------------------------------
section("Loading models")

imp_train <- readRDS(PATH_IMP_TRAIN)

bic_top <- readr::read_csv(cache_path("model_selection_BIC_top4.csv"),
                           show_col_types = FALSE) |>
  dplyr::mutate(wBIC_norm = wBIC / sum(wBIC))

models_list <- purrr::map(
  bic_top$features,
  ~ trimws(unlist(strsplit(.x, "\\s*\\+\\s*")))
)

train      <- readRDS(PATH_TRAIN)
make_weights <- make_weights_factory(
  dplyr::mutate(train,
                riesgo = forcats::fct_relevel(riesgo, NEG_CLASS, POS_CLASS))
)

message("Models in averaging set: ", nrow(bic_top))


# -----------------------------------------------------------------------------
# SECTION 4: Predict P(Threatened) for unassessed species
# -----------------------------------------------------------------------------
section("Predicting P(Threatened)")

pred_list <- vector("list", length(models_list))

for (m_idx in seq_along(models_list)) {
  feats   <- models_list[[m_idx]]
  w_model <- bic_top$wBIC_norm[m_idx]
  message("  Model ", m_idx, "/", length(models_list),
          ": ", paste(feats, collapse = " + "))
  
  preds_imp <- vector("list", imp_combined$m)
  
  for (i in seq_len(imp_combined$m)) {
    
    # Complete the imputed dataset and restore the split tag
    comp <- mice::complete(imp_combined, action = i) |>
      dplyr::mutate(.split = split_tag)
    
    # Split using the tag — robust to any row count
    comp_tr <- comp |>
      dplyr::filter(.split == "train") |>
      dplyr::select(riesgo, dplyr::all_of(feats)) |>
      dplyr::mutate(riesgo = forcats::fct_relevel(
        as.factor(riesgo), NEG_CLASS, POS_CLASS))
    
    comp_new <- comp |>
      dplyr::filter(.split == "new") |>
      dplyr::select(dplyr::all_of(feats))
    
    # Fit recipe on training rows only
    rp <- recipes::recipe(riesgo ~ ., data = comp_tr) |>
      recipes::step_zv() |>
      recipes::prep()
    
    tr <- recipes::bake(rp, new_data = comp_tr)
    nw <- recipes::bake(rp, new_data = comp_new)
    w  <- make_weights(tr$riesgo)
    
    fit <- suppressWarnings(
      stats::glm(riesgo ~ ., data = tr,
                 family = stats::binomial(), weights = w)
    )
    
    preds_imp[[i]] <- tibble::tibble(
      row_id = seq_len(nrow(nw)),
      .pred  = as.numeric(stats::predict(fit, newdata = nw,
                                         type = "response")),
      imp    = i,
      w_mod  = w_model
    )
  }
  
  pred_list[[m_idx]] <- dplyr::bind_rows(preds_imp)
}

pred_all <- dplyr::bind_rows(pred_list)

# BIC-weighted average within imputation, then across imputations
pred_pooled_new <- pred_all |>
  dplyr::group_by(imp, row_id) |>
  dplyr::summarise(.pred = sum(w_mod * .pred), .groups = "drop") |>
  dplyr::group_by(row_id) |>
  dplyr::summarise(
    p_threatened    = round(mean(.pred, na.rm = TRUE), 4),
    p_threatened_sd = round(sd(.pred,   na.rm = TRUE), 4),
    .groups = "drop"
  )


# -----------------------------------------------------------------------------
# SECTION 5: Build priority table
# -----------------------------------------------------------------------------
section("Building priority table")

priority <- has_data |>
  dplyr::mutate(row_id = dplyr::row_number()) |>
  dplyr::left_join(pred_pooled_new, by = "row_id") |>
  dplyr::mutate(
    priority_tier = dplyr::case_when(
      p_threatened >= 0.55 ~ "High",
      p_threatened >= 0.50 ~ "Medium",
      TRUE                 ~ "Low"
    ),
    priority_tier = forcats::fct_relevel(priority_tier, "High", "Medium", "Low"),
    data_quality  = dplyr::case_when(
      pct_observed >= 80 ~ "Good (>= 80%)",
      pct_observed >= 50 ~ "Moderate (50-79%)",
      TRUE               ~ "Poor (< 50%)"
    )
  ) |>
  dplyr::arrange(dplyr::desc(p_threatened)) |>
  dplyr::select(
    priority_tier, p_threatened, p_threatened_sd,
    species_full, genero, especie,
    data_quality, pct_observed, n_traits_observed, n_traits_total,
    dplyr::all_of(TRAIT_COLS)
  )

# Append species with no trait data at bottom
if (nrow(no_data) > 0) {
  no_data_rows <- no_data |>
    dplyr::mutate(
      priority_tier   = "Unranked (no trait data)",
      p_threatened    = NA_real_,
      p_threatened_sd = NA_real_,
      data_quality    = "No data"
    ) |>
    dplyr::select(
      priority_tier, p_threatened, p_threatened_sd,
      species_full, genero, especie,
      data_quality, pct_observed, n_traits_observed, n_traits_total,
      dplyr::all_of(TRAIT_COLS)
    )
  priority <- dplyr::bind_rows(priority, no_data_rows)
}

message("\nPriority tier breakdown:")
print(table(priority$priority_tier, useNA = "ifany"))

message("\nTop 20 highest priority species:")
priority |>
  dplyr::filter(!is.na(p_threatened)) |>
  dplyr::select(priority_tier, p_threatened, p_threatened_sd,
                species_full, data_quality) |>
  dplyr::slice_head(n = 20) |>
  print(n = 20)


# -----------------------------------------------------------------------------
# SECTION 6: Save outputs
# -----------------------------------------------------------------------------
section("Saving outputs")

readr::write_csv(priority, "output/tables/priority_list.csv")
message(">> Saved: output/tables/priority_list.csv  (", nrow(priority), " species)")

priority_high <- priority |> dplyr::filter(priority_tier == "High")
readr::write_csv(priority_high, "output/tables/priority_list_high.csv")
message(">> Saved: output/tables/priority_list_high.csv  (",
        nrow(priority_high), " species)")


# -----------------------------------------------------------------------------
# SECTION 7: Figure 7 — Priority distribution
# -----------------------------------------------------------------------------
section("Figure 7: Priority distribution")

plot_data <- priority |>
  dplyr::filter(!is.na(p_threatened)) |>
  dplyr::mutate(
    priority_tier = forcats::fct_relevel(priority_tier, "High", "Medium", "Low")
  )

tier_colors <- c(
  "High"   = "#d62728",
  "Medium" = "#ff7f0e",
  "Low"    = "#2c7fb8"
)

fig7 <- ggplot2::ggplot(plot_data,
                        ggplot2::aes(x = p_threatened, fill = priority_tier)) +
  ggplot2::geom_histogram(bins = 30, color = "white", linewidth = 0.3) +
  ggplot2::geom_vline(xintercept = c(0.40, 0.60),
                      linetype = "dashed", color = "grey40", linewidth = 0.7) +
  ggplot2::annotate("text", x = 0.41, y = Inf,
                    label = "Medium\nthreshold", vjust = 1.5,
                    hjust = 0, size = 3, color = "grey40") +
  ggplot2::annotate("text", x = 0.61, y = Inf,
                    label = "High\nthreshold", vjust = 1.5,
                    hjust = 0, size = 3, color = "grey40") +
  ggplot2::scale_fill_manual(values = tier_colors) +
  ggplot2::labs(
    title    = "Predicted P(Threatened) for unassessed Caribbean orchids",
    subtitle = sprintf(
      "%d species without IUCN assessment | BIC-averaged model",
      nrow(plot_data)),
    x        = "Predicted probability of being Threatened",
    y        = "Number of species",
    fill     = "Priority tier"
  ) +
  ggplot2::theme_minimal(base_size = 12) +
  ggplot2::theme(legend.position = "bottom")

ggplot2::ggsave("output/figures/fig7_priority_distribution.png",
                fig7, width = 8, height = 5, dpi = 300)
ggplot2::ggsave("output/figures/fig7_priority_distribution.svg",
                fig7, width = 8, height = 5)
message(">> Saved: output/figures/fig7_priority_distribution.png")


# -----------------------------------------------------------------------------
# SECTION 8: Append to compiled Excel workbook
# -----------------------------------------------------------------------------
if (file.exists("output/tables/orchid_results_compiled.xlsx") &&
    requireNamespace("openxlsx", quietly = TRUE)) {
  
  wb <- openxlsx::loadWorkbook("output/tables/orchid_results_compiled.xlsx")
  
  priority_export <- priority |>
    dplyr::select(priority_tier, p_threatened, p_threatened_sd,
                  species_full, genero, data_quality,
                  pct_observed, dplyr::all_of(TRAIT_COLS))
  
  # Remove existing sheet if present (avoids duplicate name error on reruns)
  if ("Priority_list" %in% names(wb)) {
    openxlsx::removeWorksheet(wb, "Priority_list")
  }
  openxlsx::addWorksheet(wb, "Priority_list")
  openxlsx::writeData(wb, "Priority_list", priority_export)
  openxlsx::setColWidths(wb, "Priority_list",
                         cols = seq_len(ncol(priority_export)),
                         widths = "auto")
  openxlsx::saveWorkbook(wb, "output/tables/orchid_results_compiled.xlsx",
                         overwrite = TRUE)
  message(">> Priority list sheet added to orchid_results_compiled.xlsx")
}

message("\n>> 07_priority_list.R complete.")
message("High priority species requiring urgent IUCN assessment: ",
        sum(priority$priority_tier == "High", na.rm = TRUE))
