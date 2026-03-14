# =============================================================================
# 99_compile_results.R
# =============================================================================
# PURPOSE: Compile all pipeline outputs into a single Excel workbook with
#          one sheet per result type. Run this after all other scripts complete.
#
# SHEETS:
#   1. Summary            -- model performance + best model at a glance
#   2. BIC_model_table    -- all 127 subsets ranked by BIC
#   3. Top_models         -- Delta-BIC <= 4 confidence set
#   4. Variable_inclusion -- BIC-weighted inclusion probability per trait
#   5. Sign_direction     -- BIC-weighted sign direction per trait
#   6. Marginal_ORs       -- univariate pooled OR per trait
#   7. Best_model_OR      -- pooled OR for best BIC model
#   8. Performance        -- ROC-AUC and PR-AUC
#   9. Thresholds         -- three decision threshold rules
#
# OUTPUT: output/tables/orchid_results_compiled.xlsx
#
# COLUMN NAME REFERENCE (from updated pipeline):
#   04_inference.R  -> marginal_OR.csv:        trait, estimate, OR, OR_lower, OR_upper, p.value
#   04_inference.R  -> pooled_OR_best_model.csv: term, estimate, std.error, OR, OR_lower, OR_upper, p.value, statistic
#   05_prediction.R -> test_metrics_AUC.csv:   metric, value, note  (long format)
#   05_prediction.R -> threshold_comparison.csv: scheme, threshold, TN, FP, FN, TP, ...
# =============================================================================

source("R/00_config.R")

if (!requireNamespace("openxlsx", quietly = TRUE)) install.packages("openxlsx")
library(openxlsx)

message("\n===== 99_compile_results.R =====")
ensure_dirs()
dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)


# -----------------------------------------------------------------------------
# Helper: read a CSV safely (returns NULL with a warning if missing)
# -----------------------------------------------------------------------------
read_safe <- function(path) {
  if (!file.exists(path)) {
    message("!! Missing: ", path, " -- sheet will be skipped")
    return(NULL)
  }
  readr::read_csv(path, show_col_types = FALSE)
}


# -----------------------------------------------------------------------------
# Load all result tables
# -----------------------------------------------------------------------------
bic_full  <- read_safe(cache_path("model_results_BIC.csv"))
bic_top   <- read_safe(cache_path("model_selection_BIC_top4.csv"))
incl_full <- read_safe(cache_path("bic_variable_inclusion_full.csv"))
sign_dir  <- read_safe("output/tables/BIC_sign_direction.csv")
marg_or   <- read_safe("output/tables/marginal_OR.csv")
best_or   <- read_safe("output/tables/pooled_OR_best_model.csv")
auc_tab   <- read_safe("output/tables/test_metrics_AUC.csv")      # long format
thr_tab   <- read_safe("output/tables/threshold_comparison.csv")


# -----------------------------------------------------------------------------
# Helper: extract a single value from the long-format AUC table
# -----------------------------------------------------------------------------
auc_val <- function(tab, metric_name) {
  if (is.null(tab)) return(NA)
  tab |> dplyr::filter(metric == metric_name) |> dplyr::pull(value)
}


# -----------------------------------------------------------------------------
# Build the Summary sheet
# -----------------------------------------------------------------------------
best_model_str <- if (!is.null(bic_full)) bic_full$features[1] else "N/A"
best_bic       <- if (!is.null(bic_full)) round(bic_full$BIC_mean[1], 2) else NA
n_top          <- if (!is.null(bic_top))  nrow(bic_top) else NA

roc_auc  <- auc_val(auc_tab, "ROC_AUC")
pr_auc   <- auc_val(auc_tab, "PR_AUC")
pr_base  <- auc_val(auc_tab, "PR_naive_baseline")

summary_rows <- list(
  c("ORCHID FLORAL VARIABILITY & EXTINCTION RISK", ""),
  c("", ""),
  c("=== MODEL SELECTION ===", ""),
  c("Best model (BIC)",               best_model_str),
  c("Best model BIC mean",            best_bic),
  c("Models in Delta-BIC <= 4 set",   n_top),
  c("", ""),
  c("=== TEST SET PERFORMANCE ===", ""),
  c("ROC-AUC (primary)",              round(roc_auc,  3)),
  c("PR-AUC  (primary)",              round(pr_auc,   3)),
  c("PR-AUC naive baseline",          round(pr_base,  3)),
  c("", ""),
  c("=== SIGN DIRECTION SUMMARY ===", ""),
  c("Trait", "Direction (dominant)")
)

if (!is.null(sign_dir)) {
  for (i in seq_len(nrow(sign_dir))) {
    direction <- dplyr::case_when(
      sign_dir$prop_neg[i] >= 0.80 ~ "Negative (robust)",
      sign_dir$prop_neg[i] >= 0.60 ~ "Negative (moderate)",
      sign_dir$prop_pos[i] >= 0.80 ~ "Positive (robust)",
      sign_dir$prop_pos[i] >= 0.60 ~ "Positive (moderate)",
      TRUE                          ~ "Mixed"
    )
    summary_rows <- c(summary_rows, list(
      c(sign_dir$term[i],
        paste0(direction,
               " (prop_neg=", round(sign_dir$prop_neg[i], 2),
               ", prop_pos=", round(sign_dir$prop_pos[i], 2), ")"))
    ))
  }
}

summary_df <- as.data.frame(
  do.call(rbind, summary_rows),
  stringsAsFactors = FALSE
)
names(summary_df) <- c("Item", "Value")


# -----------------------------------------------------------------------------
# Workbook styles
# -----------------------------------------------------------------------------
style_header  <- createStyle(fontSize = 10, fontColour = "#FFFFFF",
                              fgFill = "#4A7C9A", halign = "CENTER",
                              textDecoration = "bold", wrapText = TRUE)
style_section <- createStyle(fontSize = 10, fontColour = "#2E4057",
                              textDecoration = "bold", fgFill = "#D6E4F0")
style_data    <- createStyle(fontSize = 10, halign = "LEFT")

wb <- createWorkbook()


# -----------------------------------------------------------------------------
# Helper: add a standard data sheet
# -----------------------------------------------------------------------------
add_sheet <- function(wb, sheet_name, df, col_widths = NULL) {
  if (is.null(df) || nrow(df) == 0) {
    message("!! Skipping empty sheet: ", sheet_name)
    return(invisible(NULL))
  }
  addWorksheet(wb, sheet_name)
  writeData(wb, sheet_name, df, startRow = 1, startCol = 1,
            headerStyle = style_header)
  addStyle(wb, sheet_name, style_data,
           rows  = seq(2, nrow(df) + 1),
           cols  = seq_len(ncol(df)),
           gridExpand = TRUE)
  if (!is.null(col_widths)) {
    for (j in seq_along(col_widths)) {
      setColWidths(wb, sheet_name, cols = j, widths = col_widths[j])
    }
  } else {
    setColWidths(wb, sheet_name, cols = seq_len(ncol(df)), widths = "auto")
  }
  freezePane(wb, sheet_name, firstRow = TRUE)
  message(">> Sheet added: ", sheet_name, "  (", nrow(df), " rows)")
}


# -----------------------------------------------------------------------------
# Sheet 1: Summary
# -----------------------------------------------------------------------------
addWorksheet(wb, "Summary")
writeData(wb, "Summary", summary_df, startRow = 1, colNames = FALSE)
setColWidths(wb, "Summary", cols = 1, widths = 45)
setColWidths(wb, "Summary", cols = 2, widths = 45)
section_rows <- which(grepl("^===", summary_df$Item))
if (length(section_rows) > 0) {
  addStyle(wb, "Summary", style_section,
           rows = section_rows, cols = 1:2, gridExpand = TRUE)
}
message(">> Sheet added: Summary")


# -----------------------------------------------------------------------------
# Sheet 2: BIC model table (all 127 subsets)
# -----------------------------------------------------------------------------
if (!is.null(bic_full)) {
  add_sheet(wb, "BIC_model_table",
            dplyr::select(bic_full, rank, k_predictors, features,
                          BIC_mean, delta_BIC, wBIC,
                          AIC_mean, AICc_mean, BIC_n_ok),
            col_widths = c(6, 14, 55, 10, 10, 10, 10, 10, 10))
}


# -----------------------------------------------------------------------------
# Sheet 3: Top models (Delta-BIC <= 4)
# -----------------------------------------------------------------------------
if (!is.null(bic_top)) {
  add_sheet(wb, "Top_models",
            dplyr::select(bic_top, rank, k_predictors, features,
                          BIC_mean, delta_BIC, wBIC, wBIC_norm),
            col_widths = c(6, 14, 55, 10, 10, 10, 10))
}


# -----------------------------------------------------------------------------
# Sheet 4: Variable inclusion probabilities
# -----------------------------------------------------------------------------
if (!is.null(incl_full)) {
  add_sheet(wb, "Variable_inclusion", incl_full,
            col_widths = c(25, 18))
}


# -----------------------------------------------------------------------------
# Sheet 5: Sign direction
# -----------------------------------------------------------------------------
if (!is.null(sign_dir)) {
  add_sheet(wb, "Sign_direction",
            dplyr::select(sign_dir, term, prop_neg, prop_pos,
                          w_neg, w_pos, total_w),
            col_widths = c(25, 12, 12, 12, 12, 12))
}


# -----------------------------------------------------------------------------
# Sheet 6: Marginal ORs
# Column names from 04_inference.R: trait, estimate, OR, OR_lower, OR_upper, p.value
# -----------------------------------------------------------------------------
if (!is.null(marg_or)) {
  marg_display <- marg_or |>
    dplyr::mutate(
      CI_95 = paste0("[", round(OR_lower, 3), ", ", round(OR_upper, 3), "]")
    ) |>
    dplyr::select(trait, OR, CI_95, estimate, p.value) |>
    dplyr::arrange(p.value)
  add_sheet(wb, "Marginal_ORs", marg_display,
            col_widths = c(25, 10, 20, 12, 12))
}


# -----------------------------------------------------------------------------
# Sheet 7: Best model OR
# Column names from 04_inference.R: term, estimate, std.error, OR, OR_lower, OR_upper, p.value
# Intercept already excluded by 04_inference.R
# -----------------------------------------------------------------------------
if (!is.null(best_or)) {
  best_display <- best_or |>
    dplyr::mutate(
      CI_95 = paste0("[", round(OR_lower, 3), ", ", round(OR_upper, 3), "]")
    ) |>
    dplyr::select(term, OR, CI_95, estimate, std.error, p.value)
  add_sheet(wb, "Best_model_OR", best_display,
            col_widths = c(25, 10, 20, 12, 12, 12))
}


# -----------------------------------------------------------------------------
# Sheet 8: Performance
# auc_tab is long format: metric, value, note (from 05_prediction.R)
# -----------------------------------------------------------------------------
if (!is.null(auc_tab)) {
  add_sheet(wb, "Performance",
            dplyr::select(auc_tab, metric, value, note),
            col_widths = c(30, 12, 55))
}


# -----------------------------------------------------------------------------
# Sheet 9: Thresholds
# -----------------------------------------------------------------------------
if (!is.null(thr_tab)) {
  add_sheet(wb, "Thresholds",
            dplyr::select(thr_tab, scheme, threshold,
                          TN, FP, FN, TP,
                          precision, recall, f1,
                          specificity, accuracy, total_cost),
            col_widths = c(25, 12, 8, 8, 8, 8, 12, 12, 10, 12, 12, 12))
}


# -----------------------------------------------------------------------------
# Save workbook
# -----------------------------------------------------------------------------
out_path <- "output/tables/orchid_results_compiled.xlsx"
saveWorkbook(wb, out_path, overwrite = TRUE)
message("\n>> Results compiled: ", out_path)
message(">> Sheets: ", paste(names(wb), collapse = ", "))
