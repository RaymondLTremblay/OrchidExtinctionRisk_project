# =============================================================================
# 01_data_prep.R
# =============================================================================
# PURPOSE: Load the raw orchid dataset, recode the conservation status into
#          a binary outcome, and create a stratified train/test split.
#
# INPUTS:
#   data/raw/<RAW_DATA_FILE>   (set in 00_config.R)
#
# OUTPUTS (saved to data/processed/ and cache/):
#   data/processed/orchid_clean.csv   -- full cleaned dataset
#   cache/train.rds                   -- training split (70%)
#   cache/test.rds                    -- test split (30%)
#   cache/all_preds.rds               -- character vector of predictor names
#
# PREDICTOR SELECTION DECISIONS (document here for Methods transparency):
#   INCLUDED (7 floral CV traits):
#     Cv_un_sepal_w, Cv_un_sepal_l   -- outer perianth; controls pollinator approach
#     Cv_un_petal_w, Cv_un_petal_l   -- lateral display elements
#     Cv_un_labellum_l, Cv_un_labellum_w -- landing platform for pollinators
#     Cv_un_column_l                 -- reproductive precision structure
#
#   EXCLUDED with rationale:
#     Cv_un_flower_stem  -- vegetative/structural trait; not part of the floral
#                           display or pollinator-fit hypothesis being tested
#     Cv_un_leaf_width   -- vegetative trait; not directly relevant to pollination
#                           interactions or the floral morphology framework
#     Cv_un_mean         -- a derived summary column, not an independent trait
#
#   EXCLUDED covariates:
#     location (region)  -- Australia / Caribbean / Vietnam are unbalanced in
#                           sample size; adding region as a fixed effect would
#                           inflate model complexity without stable estimates
#                           in the smaller groups. Noted as a limitation in MS.
#     genero, especie    -- identifiers, not predictors
#     categoria_riego_red_list, categoria_riesgo -- raw IUCN text used only to
#                           derive the binary outcome; not used as predictors
# =============================================================================

source("R/00_config.R")   # load all settings, helpers, and packages


# -----------------------------------------------------------------------------
# STEP 1: Load raw data
# -----------------------------------------------------------------------------
message("\n===== 01_data_prep.R =====")
message(">> Loading: ", RAW_DATA_FILE)

raw <- readr::read_csv(RAW_DATA_FILE, show_col_types = FALSE)
message(">> Raw data: ", nrow(raw), " rows x ", ncol(raw), " columns")
message(">> Columns present: ", paste(names(raw), collapse = ", "))

raw <- raw %>% filter(location %in% LOCATIONS_KEEP)


# -----------------------------------------------------------------------------
# STEP 2: Select columns -- keep only outcome + the 7 focal floral CV traits
# -----------------------------------------------------------------------------
# VEGETATIVE traits (Cv_un_flower_stem, Cv_un_leaf_width) are excluded because
# the hypothesis concerns FLORAL morphological variability and its link to
# pollinator compatibility and extinction risk. Including vegetative traits
# would mix two different biological dimensions and dilute the floral signal.
#
# Cv_un_mean is excluded because it is a row-average of the other CV columns
# and is therefore a linear combination of predictors already in the model.
#
# If you want to run a sensitivity analysis that includes vegetative traits,
# add them back here and re-run the full pipeline.

FLORAL_CV_TRAITS <- c(
  "Cv_un_sepal_w",    # sepal width   -- outer perianth, pollinator approach
  "Cv_un_sepal_l",    # sepal length  -- outer perianth, flower silhouette
  "Cv_un_petal_w",    # petal width   -- lateral display, landing cues
  "Cv_un_petal_l",    # petal length  -- lateral display, approach geometry
  "Cv_un_labellum_l", # labellum length -- landing platform longitudinal axis
  "Cv_un_labellum_w", # labellum width  -- landing platform lateral axis
  "Cv_un_column_l"    # column length -- reproductive precision structure
)

# NOTE (2026 revision): we now ALSO carry taxonomy identifier columns through the
# pipeline so that species can be matched to a phylogeny in 09_phylogeny.R. These
# are ID columns only -- they are NOT predictors and are NOT used in imputation
# (02_imputation.R selects riesgo + all_preds only) or in the model formulas.
# Because mice::complete() preserves row order, species/genus can be re-attached to
# the imputed training data by row index (see 10_phylo_model_selection.R).
dat <- raw |>
  dplyr::mutate(species = paste(genero, especie)) |>   # binomial for OTL matching
  dplyr::select(
    riesgo,                    # outcome: raw IUCN conservation status text
    genero, especie, species,  # taxonomy IDs (non-predictors; for phylogeny)
    dplyr::all_of(FLORAL_CV_TRAITS)
  )

message(">> Columns selected (", ncol(dat), "): ", paste(names(dat), collapse = ", "))
message(">> Columns intentionally excluded:")
message("     Cv_un_flower_stem -- vegetative, outside floral hypothesis")
message("     Cv_un_leaf_width  -- vegetative, outside floral hypothesis")
message("     Cv_un_mean        -- derived summary column, not independent")
message("     location          -- regional covariate excluded: unbalanced")


# -----------------------------------------------------------------------------
# STEP 3: Recode conservation status to binary outcome
# -----------------------------------------------------------------------------
# IUCN categories are collapsed as defined in 00_config.R.
# Species with unrecognized or missing status are removed.

dat <- dat |>
  dplyr::filter(riesgo %in% c(THREATENED_CATS, NOT_THREATENED_CATS)) |>
  dplyr::mutate(
    riesgo = dplyr::case_when(
      riesgo %in% THREATENED_CATS     ~ POS_CLASS,
      riesgo %in% NOT_THREATENED_CATS ~ NEG_CLASS,
      .default = NA_character_
    ),
    # Ordered factor: NEG_CLASS = level 1 (reference), POS_CLASS = level 2
    riesgo = factor(riesgo, levels = c(NEG_CLASS, POS_CLASS))
  )

message(">> After status recoding: ", nrow(dat), " species retained")
message(">> Class counts:")
print(table(dat$riesgo, useNA = "always"))


# -----------------------------------------------------------------------------
# STEP 4: Coerce CV columns to numeric
# -----------------------------------------------------------------------------
# Some source books report ranges as text (e.g. "0.12-0.45").
# as.numeric() will coerce these to NA -- which MICE handles in 02_imputation.R.
# A warning here is expected and OK.

dat <- dat |>
  dplyr::mutate(
    dplyr::across(dplyr::starts_with("Cv_un_"),
                  \(x) suppressWarnings(as.numeric(x)))
  )

# Sanity check: no negative CVs in the raw data
neg_check <- dat |>
  dplyr::summarise(dplyr::across(dplyr::starts_with("Cv_un_"),
                                  \(x) sum(x < 0, na.rm = TRUE)))
if (any(neg_check > 0)) {
  warning("!! Negative CV values found in raw data -- inspect before proceeding:")
  print(neg_check[, neg_check > 0])
}

message(">> Missing values per column:")
print(colSums(is.na(dat)))


# -----------------------------------------------------------------------------
# STEP 5: Build the final predictor list
# -----------------------------------------------------------------------------
# Start from FLORAL_CV_TRAITS defined in 00_config.R (the 7 focal traits).
# Then drop any that are entirely NA in this dataset -- a trait that has no
# observed values cannot be imputed and would contribute nothing to the model.

not_all_na <- vapply(dat[FLORAL_CV_TRAITS],
                     \(x) sum(!is.na(x)) > 0, logical(1))

if (any(!not_all_na)) {
  message(">> Dropping all-NA predictors (no observed values to impute from): ",
          paste(FLORAL_CV_TRAITS[!not_all_na], collapse = ", "))
}

all_preds <- FLORAL_CV_TRAITS[not_all_na]
message(">> Final predictor set (", length(all_preds), " traits): ",
        paste(all_preds, collapse = ", "))
stopifnot(length(all_preds) > 0)


# -----------------------------------------------------------------------------
# STEP 6: Stratified train/test split
# -----------------------------------------------------------------------------
# Stratification on 'riesgo' ensures the same class prevalence in both folds.
# This is critical because the dataset is imbalanced (~70% Threatened).

set.seed(SEED)
split <- rsample::initial_split(dat, prop = TRAIN_PROP, strata = riesgo)
train <- rsample::training(split)
test  <- rsample::testing(split)

message("\n>> Train set: n = ", nrow(train))
print(table(train$riesgo))
message(">> Test set:  n = ", nrow(test))
print(table(test$riesgo))


# -----------------------------------------------------------------------------
# STEP 7: Save outputs
# -----------------------------------------------------------------------------

readr::write_csv(dat,   "data/processed/orchid_clean.csv")
cache_write(train,      "train.rds")
cache_write(test,       "test.rds")
cache_write(all_preds,  "all_preds.rds")

message("\n>> 01_data_prep.R complete.")
