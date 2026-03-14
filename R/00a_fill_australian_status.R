# =============================================================================
# 00a_fill_australian_status.R
#
# PURPOSE: Before any cleaning or modelling, fill in missing conservation
#          status for Australian orchids in the raw dataset.
#
# PROBLEM: 763 Australian species have riesgo == "Other/Blank" because
#          Australia uses its own national list (EPBC Act) rather than IUCN,
#          and the original web scraping returned nothing for these species.
#
# APPROACH:
#   1. Extract Australian species with missing status (riesgo == "Other/Blank")
#   2. Query the Atlas of Living Australia (ALA) via the {galah} package
#      to retrieve federal EPBC conservation status for each species
#   3. Map EPBC categories -> IUCN-equivalent riesgo categories
#   4. Patch the raw dataset and write an updated CSV
#
# OUTPUT:  data/raw/Orchid_list_FINAL_filled.csv   (use this in 00_config.R)
#          data/raw/australia_status_lookup.csv     (audit trail)
#
# NOTES:
#   - Requires internet connection to query ALA
#   - Install galah if needed: install.packages("galah")
#   - No ALA account or API key needed for species list lookups
#   - Species not found in ALA are left as "Other/Blank" (conservative)
# =============================================================================

library(tidyverse)

if (!requireNamespace("galah", quietly = TRUE)) install.packages("galah")
library(galah)

# -----------------------------------------------------------------------------
# PATHS
# -----------------------------------------------------------------------------
RAW_FILE    <- "data/raw/Orchid_list_FINAL.csv"
OUT_FILE    <- "data/raw/Orchid_list_FINAL_filled.csv"
LOOKUP_FILE <- "data/raw/australia_status_lookup.csv"

# -----------------------------------------------------------------------------
# EPBC -> riesgo mapping
#
# EPBC Act categories map cleanly onto IUCN equivalents.
# "Conservation Dependent" = Near Threatened = Not Threatened (conservative).
# Species with no EPBC listing = Least Concern = Not Threatened.
# Extinct species are set to Other/Blank so 00_config.R excludes them.
# -----------------------------------------------------------------------------
EPBC_TO_RIESGO <- tribble(
  ~epbc_status,               ~riesgo_new,
  "Critically Endangered",    "Threatened",
  "Endangered",               "Threatened",
  "Vulnerable",               "Threatened",
  "Conservation Dependent",   "Not Threatened",
  "not listed",               "Not Threatened",
  "Extinct",                  "Other/Blank",
  "Extinct in the Wild",      "Other/Blank"
)

# -----------------------------------------------------------------------------
# 1. LOAD RAW DATA
# -----------------------------------------------------------------------------
cat("Loading raw data...\n")
raw <- read_csv(RAW_FILE, show_col_types = FALSE)

cat(sprintf("  Total rows: %d\n", nrow(raw)))
cat("\n  Status breakdown by location (before fill):\n")
print(table(raw$location, raw$riesgo))

# -----------------------------------------------------------------------------
# 2. IDENTIFY AUSTRALIAN SPECIES WITH MISSING STATUS
# -----------------------------------------------------------------------------
# Use species_full (proper case "Genus species") for ALA queries
aus_missing <- raw %>%
  filter(location == "Australia", riesgo == "Other/Blank") %>%
  distinct(species_full) %>%
  pull(species_full)

cat(sprintf("\n  Australian species to query: %d\n", length(aus_missing)))

# -----------------------------------------------------------------------------
# 3. QUERY ALA FOR EPBC STATUS
#
# galah::search_taxa()  - matches names to ALA taxonomy
# galah::atlas_species() - retrieves species info including conservation status
#
# Queried in batches of 50; errors caught per-batch so one failure
# does not abort the whole run.
# -----------------------------------------------------------------------------
cat("\nQuerying Atlas of Living Australia (ALA) for EPBC status...\n")
cat("This may take several minutes for 763 species.\n\n")

galah_config(verbose = FALSE)

query_epbc_status <- function(species_names, batch_size = 50) {

  all_results <- list()
  batches     <- split(species_names,
                       ceiling(seq_along(species_names) / batch_size))

  for (i in seq_along(batches)) {
    batch <- batches[[i]]
    cat(sprintf("  Batch %d / %d  (%d species)...\n",
                i, length(batches), length(batch)))

    for (sp in batch) {
      tryCatch({
        # Match single species name to ALA taxonomy
        matched <- search_taxa(sp)

        if (is.na(matched$taxon_concept_id[1])) {
          all_results[[sp]] <- tibble(
            species_full  = sp,
            ala_match     = "not found",
            accepted_name = NA_character_,
            epbc_status   = NA_character_,
            note          = "no ALA match"
          )
        } else {
          # Get species profile which includes conservation status
          profile <- search_taxa(sp) |>
            collect()

          # Conservation status is in the conservationStatus field
          # Format: "EPBC Act: Endangered" or "EPBC Act: Vulnerable" etc.
          cons_status <- NA_character_
          if ("conservationStatus" %in% names(profile)) {
            cons_raw <- profile$conservationStatus[1]
            if (!is.null(cons_raw) && !is.na(cons_raw)) {
              # Extract the EPBC category from the string
              epbc_match <- str_extract(
                cons_raw,
                "(?i)(critically endangered|endangered|vulnerable|conservation dependent|extinct in the wild|extinct)"
              )
              if (!is.na(epbc_match)) {
                cons_status <- str_to_title(epbc_match)
              }
            }
          }

          if (is.na(cons_status)) cons_status <- "not listed"

          all_results[[sp]] <- tibble(
            species_full  = sp,
            ala_match     = "found",
            accepted_name = matched$scientific_name[1],
            epbc_status   = cons_status,
            note          = ifelse(cons_status == "not listed",
                                   "found, no EPBC listing",
                                   "found with EPBC status")
          )
        }

      }, error = function(e) {
        all_results[[sp]] <<- tibble(
          species_full  = sp,
          ala_match     = "error",
          accepted_name = NA_character_,
          epbc_status   = NA_character_,
          note          = conditionMessage(e)
        )
      })
    }

    Sys.sleep(0.5)  # polite pause between batches
  }

  bind_rows(all_results)
}

lookup <- query_epbc_status(aus_missing)

# -----------------------------------------------------------------------------
# 4. MAP EPBC -> riesgo
# -----------------------------------------------------------------------------
lookup <- lookup %>%
  left_join(EPBC_TO_RIESGO, by = "epbc_status") %>%
  mutate(riesgo_new = replace_na(riesgo_new, "Other/Blank"))

# Summary
cat("\n--- ALA Query Summary ---\n")
cat(sprintf("  Total queried:    %d\n", nrow(lookup)))
cat(sprintf("  Found in ALA:     %d\n", sum(lookup$ala_match == "found")))
cat(sprintf("  Not found in ALA: %d\n", sum(lookup$ala_match == "not found")))
cat(sprintf("  Errors:           %d\n", sum(str_detect(lookup$ala_match, "error"))))
cat("\n  EPBC status breakdown:\n")
print(table(lookup$epbc_status, useNA = "ifany"))
cat("\n  Mapped riesgo breakdown:\n")
print(table(lookup$riesgo_new, useNA = "ifany"))

# Save audit trail
write_csv(lookup, LOOKUP_FILE)
cat(sprintf("\n  Audit table saved: %s\n", LOOKUP_FILE))

# -----------------------------------------------------------------------------
# 5. PATCH THE RAW DATASET
# -----------------------------------------------------------------------------
cat("\nPatching raw dataset...\n")

# Named vector: species_full -> riesgo_new
status_patch <- lookup %>%
  select(species_full, riesgo_new) %>%
  deframe()

raw_filled <- raw %>%
  mutate(
    riesgo_original = riesgo,
    riesgo = case_when(
      location    == "Australia"    &
        riesgo    == "Other/Blank"  &
        species_full %in% names(status_patch) ~ status_patch[species_full],
      TRUE ~ riesgo
    )
  )

n_changed <- sum(raw_filled$riesgo != raw_filled$riesgo_original, na.rm = TRUE)
cat(sprintf("  Rows updated: %d\n", n_changed))

cat("\n  Australia status breakdown AFTER fill:\n")
raw_filled %>%
  filter(location == "Australia") %>%
  count(riesgo) %>%
  print()

cat("\n  Full breakdown by location AFTER fill:\n")
print(table(raw_filled$location, raw_filled$riesgo))

# -----------------------------------------------------------------------------
# 6. SAVE
# -----------------------------------------------------------------------------
write_csv(raw_filled, OUT_FILE)
cat(sprintf("\nFilled dataset saved: %s\n", OUT_FILE))
cat('\nNext step: in 00_config.R change RAW_FILE to:\n')
cat('  RAW_FILE <- "data/raw/Orchid_list_FINAL_filled.csv"\n\n')

# -----------------------------------------------------------------------------
# 7. SPOT CHECK
# -----------------------------------------------------------------------------
cat("--- Spot check: first 20 species whose status changed ---\n")
raw_filled %>%
  filter(riesgo != riesgo_original) %>%
  distinct(species_full, riesgo_original, riesgo) %>%
  slice_head(n = 20) %>%
  print()
