# =============================================================================
# 00_config.R
# =============================================================================
# PURPOSE: Central configuration for the entire analysis pipeline.
#          Every other script sources this file first with:
#            source("R/00_config.R")
#          Change settings HERE only -- do not scatter magic numbers across scripts.
#
# WHAT THIS FILE DOES:
#   1. Declares all tunable constants (seed, imputation settings, thresholds, etc.)
#   2. Sets up folder paths and full file path constants
#   3. Defines shared helper functions used by multiple scripts
#   4. Loads all required packages
# =============================================================================

# -----------------------------------------------------------------------------
# SECTION 1: Reproducibility
# -----------------------------------------------------------------------------
SEED <- 20260127
set.seed(SEED)


# -----------------------------------------------------------------------------
# SECTION 2: Data file and predictor set
# -----------------------------------------------------------------------------
RAW_DATA_FILE <- "data/raw/Orchid_list_FINAL.csv"

# Regions to keep. The analysis is restricted to the CARIBBEAN only: all floral
# measurements come from a single source (Ackerman), which holds data-collection
# method constant. Preliminary work showed Australian taxa behaved differently,
# so mixing regions/sources would introduce between-source heterogeneity.
# (01_data_prep.R filters raw data on `location %in% LOCATIONS_KEEP`.)
LOCATIONS_KEEP <- c("Caribbean")

# The 7 focal FLORAL CV traits used as predictors.
# Excluded: Cv_un_flower_stem, Cv_un_leaf_width (vegetative, outside hypothesis),
#           Cv_un_mean (derived summary, linear combination of other predictors),
#           location (unbalanced group sizes across regions).
# To add/remove traits, edit this vector; the pipeline adapts automatically.
FLORAL_CV_TRAITS <- c(
  "Cv_un_sepal_w", # sepal width   -- outer perianth, pollinator approach
  "Cv_un_sepal_l", # sepal length  -- outer perianth, flower silhouette
  "Cv_un_petal_w", # petal width   -- lateral display, landing cues
  "Cv_un_petal_l", # petal length  -- lateral display, approach geometry
  "Cv_un_labellum_l", # labellum length -- landing platform longitudinal axis
  "Cv_un_labellum_w", # labellum width  -- landing platform lateral axis
  "Cv_un_column_l" # column length -- reproductive precision structure
)

# Alias: TRAIT_COLS and FLORAL_CV_TRAITS are identical.
# Scripts may use either name.
TRAIT_COLS <- FLORAL_CV_TRAITS


# -----------------------------------------------------------------------------
# SECTION 3: Outcome encoding
# -----------------------------------------------------------------------------
POS_CLASS <- "Threatened" # positive class (what we want to detect)
NEG_CLASS <- "Not_Threatened" # negative class (reference)

THREATENED_CATS <- c(
  "Threatened",
  "Extinct",
  "Critically Endangered",
  "Endangered",
  "Vulnerable",
  "Near Threatened",
  "Extinct in the Wild"
)

NOT_THREATENED_CATS <- c("Not Threatened", "Least Concern")


# -----------------------------------------------------------------------------
# SECTION 4: Train/test split
# -----------------------------------------------------------------------------
TRAIN_PROP <- 0.70 # 70% training, 30% held-out test


# -----------------------------------------------------------------------------
# SECTION 5: Multiple imputation settings
# -----------------------------------------------------------------------------
M_IMPUTE <- 100 # number of imputed datasets
IMPUTE_METHOD <- "pmm" # predictive mean matching
MAXIT_MICE <- 20 # MICE Gibbs iterations (increase if convergence is poor)


# -----------------------------------------------------------------------------
# SECTION 6: Model selection settings
# -----------------------------------------------------------------------------
SELECTION_CRIT <- "BIC" # primary criterion (must match MS); also "AICc" or "AIC"
DELTA_THRESHOLD <- 2 # Delta-BIC <= 4 defines the model-averaging set
CORR_THRESH <- 0.90 # collinearity threshold: drop one of any pair with |r| >= this


# -----------------------------------------------------------------------------
# SECTION 7: Cost-sensitive threshold settings
# -----------------------------------------------------------------------------
COST_FN <- 5 # penalty for false negatives (missed Threatened species)
COST_FP <- 1 # penalty for false positives (unnecessary follow-up)
PR_MIN_SPEC <- 0.10 # minimum specificity for constrained PR-maxF1 threshold


# -----------------------------------------------------------------------------
# SECTION 8: Parallelisation
# -----------------------------------------------------------------------------
PARALLEL <- TRUE
N_WORKERS <- max(1L, parallel::detectCores(logical = TRUE) - 1L)


# -----------------------------------------------------------------------------
# SECTION 9: Folder and file paths
# -----------------------------------------------------------------------------
# Directories (relative to project root)
DIR_DATA_RAW <- "data/raw"
DIR_DATA_PROC <- "data/processed"
DIR_CACHE <- "cache"
DIR_FIGS <- "figs"
DIR_OUTPUT <- "output"

# Full file path constants -- use these in scripts instead of hardcoded strings
PATH_RAW_DATA <- RAW_DATA_FILE
PATH_TRAIN <- file.path(DIR_CACHE, "train.rds")
PATH_TEST <- file.path(DIR_CACHE, "test.rds")
PATH_IMP_TRAIN <- file.path(DIR_CACHE, "imp_train.rds")
PATH_IMP_TEST <- file.path(DIR_CACHE, "imp_test.rds")
PATH_ALL_PREDS <- file.path(DIR_CACHE, "all_preds.rds")

# Create directories if they do not exist
for (d in c(DIR_DATA_RAW, DIR_DATA_PROC, DIR_CACHE, DIR_FIGS, DIR_OUTPUT)) {
  if (!dir.exists(d)) dir.create(d, recursive = TRUE, showWarnings = FALSE)
}


# -----------------------------------------------------------------------------
# SECTION 10: Cache helpers
# -----------------------------------------------------------------------------
# cache_path()  -- full path to a file inside DIR_CACHE
# cache_read()  -- load RDS if it exists; return NULL otherwise
# cache_write() -- save RDS with confirmation message

cache_path <- function(filename) file.path(DIR_CACHE, filename)

cache_read <- function(filename) {
  path <- cache_path(filename)
  if (!file.exists(path)) {
    return(NULL)
  }
  obj <- readRDS(path)
  if (is.data.frame(obj) && nrow(obj) == 0L) {
    message("!! cache_read: ", filename, " is empty -- ignoring.")
    return(NULL)
  }
  message(">> Loaded from cache: ", filename)
  obj
}

cache_write <- function(object, filename) {
  saveRDS(object, cache_path(filename))
  message(">> Saved to cache: ", filename)
  invisible(object)
}


# -----------------------------------------------------------------------------
# SECTION 11: Shared helper functions
# -----------------------------------------------------------------------------

# section() -- visible console divider for script progress reporting
section <- function(title) {
  bar <- paste(rep("=", 60), collapse = "")
  message("\n", bar, "\n  ", title, "\n", bar)
}

# ensure_dirs() -- create all project directories (safe to call repeatedly)
ensure_dirs <- function() {
  dirs <- c(DIR_DATA_RAW, DIR_DATA_PROC, DIR_CACHE, DIR_FIGS, DIR_OUTPUT)
  invisible(lapply(dirs, dir.create, showWarnings = FALSE, recursive = TRUE))
}

# make_weights_factory() -- inverse-frequency class weight function
# Returns a function: given a factor vector, returns per-observation weights
# so that each class contributes equally to model fitting.
# Formula: weight = N / (C * n_class), where C = number of classes.
make_weights_factory <- function(train_df) {
  N <- nrow(train_df)
  C <- nlevels(train_df$riesgo)
  w_map <- train_df |>
    dplyr::count(riesgo) |>
    dplyr::mutate(w = N / (C * n)) |>
    dplyr::select(riesgo, w)

  function(y_factor) {
    w <- dplyr::left_join(
      tibble::tibble(riesgo = y_factor),
      w_map,
      by = "riesgo"
    )$w
    w[!is.finite(w)] <- mean(w, na.rm = TRUE)
    w
  }
}


# -----------------------------------------------------------------------------
# SECTION 12: Package loading
# -----------------------------------------------------------------------------
suppressPackageStartupMessages({
  library(tidyverse) # data manipulation and ggplot2
  library(tidymodels) # recipes (preprocessing) and yardstick (metrics)
  library(mice) # multiple imputation by chained equations
  library(furrr) # parallel purrr (used in subset scoring)
  library(broom) # tidy model summaries
  library(glue) # string interpolation for messages
  library(forcats) # factor handling
  library(readr) # fast CSV reading/writing
  library(tibble) # modern data frames
  library(rsample) # train/test splitting
})

message(
  ">> 00_config.R loaded.",
  "\n   Seed = ",
  SEED,
  " | Criterion = ",
  SELECTION_CRIT,
  " | m = ",
  M_IMPUTE,
  " | Traits = ",
  length(FLORAL_CV_TRAITS)
)
