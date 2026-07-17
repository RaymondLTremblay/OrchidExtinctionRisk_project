# =============================================================================
# SCRIPT:  01_extract_ackerman_2014.R
# FOLDER:  pdf_extraction/
# PROJECT: OrchidExtinctionRisk
# PURPOSE: Extract floral morphology measurements (sepal, petal, labellum,
#          column dimensions) from:
#
#            Ackerman JD (2014) Orchids of the Greater Antilles.
#            Flora of the Greater Antilles — Orchidaceae.
#            Memoirs of The New York Botanical Garden, Volume 109.
#
#          The PDF is split into two parts due to file size limits:
#            docs/Ackerman_2014_part1.pdf  (pages 1-311)
#            docs/Ackerman_2014_part2.pdf  (pages 312-622)
#
#          Measurement format in this flora:
#            "sepals ... 10-25 × 3-8 mm"   (length × width)
#            "petals ... 10-22 × 4-6 mm"
#            "labellum ... 8-15 × 5-10 mm"
#            "column ... 5-8 mm long"
#
# INPUT:
#   docs/Ackerman_2014_part1.pdf
#   docs/Ackerman_2014_part2.pdf
#
# OUTPUT:
#   pdf_extraction/output/ackerman_2014_measurements.csv
#     — min/max measurements per species per trait, all in mm
#     — source column = "Ackerman_2014"
#
# USAGE:
#   After running, merge output into master pipeline via:
#   source(here("scripts", "05_merge_traits.R"))
#   source(here("scripts", "06_cv_estimation.R"))
#
# DEPENDENCIES:
#   pdftools, here, tidyverse
#   install.packages("pdftools") if not installed
#
# NOTES:
#   - Species names validated against known orchid genera list
#   - Only entries with >= 2 parsed traits are retained
#   - Column measurements validated for biological plausibility (0.5-100 mm)
#   - Known issues: some species have measurements split across PDF pages;
#     these may be partially extracted
#
# AUTHOR:  RLT
# DATE:    2026
# =============================================================================


# -----------------------------------------------------------------------------
# 1. Packages
# -----------------------------------------------------------------------------
suppressPackageStartupMessages({
  library(here)
  library(tidyverse)
  library(pdftools)
})


# -----------------------------------------------------------------------------
# 2. Paths
# -----------------------------------------------------------------------------
dir.create(here("pdf_extraction", "output", "by_source"),
           recursive = TRUE, showWarnings = FALSE)

PDF_PART1  <- here("docs", "Ackerman_2014", "Ackerman_2014_part1.pdf")
PDF_PART2  <- here("docs", "Ackerman_2014", "Ackerman_2014_part2.pdf")
PATH_OUT   <- here("pdf_extraction", "output", "by_source", "ackerman_2014_measurements.csv")


# -----------------------------------------------------------------------------
# 3. Helpers
# -----------------------------------------------------------------------------
section <- function(title) {
  bar <- paste(rep("=", 60), collapse = "")
  message("\n", bar, "\n  ", title, "\n", bar)
}

# Normalize Unicode dashes to ASCII hyphen
normalize_dashes <- function(s) {
  s <- gsub("\u2013|\u2014|\u2012|\u2015", "-", s)  # en/em dashes
  s <- gsub("\\s*-\\s*", "-", s)                     # spaces around hyphens
  s
}

# Known valid orchid genera (expand as needed)
KNOWN_GENERA <- c(
  "Acampe", "Acianthera", "Acineta", "Acostaea", "Ada", "Adenochilus",
  "Aerides", "Amesiella", "Anacamptis", "Angraecum", "Ansellia",
  "Aplectrum", "Arundina", "Atopoglossum", "Basiphyllaea", "Bletia",
  "Brassavola", "Brassia", "Broughtonia", "Bulbophyllum", "Caladenia",
  "Calanthe", "Catasetum", "Cattleya", "Chiloglottis", "Chloidia",
  "Coelia", "Coilostylis", "Comparettia", "Cranichis", "Cryptosaccus",
  "Cycnoches", "Dactylorhiza", "Dendrobium", "Dendrophylax", "Dichaea",
  "Dimerandra", "Dilomilis", "Disa", "Dryadella", "Elleanthus",
  "Epidendrum", "Epipactis", "Eulophia", "Fuertesiella", "Gomesa",
  "Goodyera", "Govenia", "Habenaria", "Heterotaxis", "Homalopetalum",
  "Ionopsis", "Isochilus", "Leochilus", "Lepanthes", "Liparis",
  "Lycaste", "Malaxis", "Masdevallia", "Maxillaria", "Mesadenella",
  "Microchilus", "Nidema", "Oeceoclades", "Oncidium", "Ophrys",
  "Orchis", "Pleurothallis", "Polystachya", "Ponera", "Prescottia",
  "Prosthechea", "Pterostylis", "Restrepia", "Rodriguezia",
  "Sarcoglottis", "Schomburgkia", "Seraphyta", "Sobralia", "Spathiger",
  "Specklinia", "Spiranthes", "Stelis", "Tetramicra", "Thelymitra",
  "Tolumnia", "Triphora", "Vanilla", "Zygopetalum", "Zygopetalon",
  "Zeuxine", "Brassia", "Dichaea", "Habenaria", "Leochilus", "Oncidium"
)

is_valid_species <- function(name) {
  parts <- strsplit(trimws(name), "\\s+")[[1]]
  if (length(parts) < 2) return(FALSE)
  genus   <- parts[1]
  epithet <- parts[2]
  # Genus must be in known list OR follow botanical naming conventions
  if (genus %in% KNOWN_GENERA) return(TRUE)
  # Unknown genus: apply strict filters
  if (nchar(genus) < 5) return(FALSE)
  if (!grepl("[aeiou]", tolower(genus))) return(FALSE)  # must have vowels
  if (!grepl("^[A-Z][a-z]+$", genus)) return(FALSE)   # proper capitalisation
  if (!grepl("^[a-z]+$", epithet)) return(FALSE)       # lowercase epithet
  if (nchar(epithet) < 3) return(FALSE)
  # Exclude common non-genus words
  stop_words <- c("flora", "genera", "notes", "history", "central", "north",
                  "south", "east", "west", "contributed", "published",
                  "species", "while", "annales", "berichte", "beihefte",
                  "zeitschrift", "plantarum", "facultad", "histoire",
                  "british", "botanica", "botanical", "bulletin")
  if (tolower(genus) %in% stop_words) return(FALSE)
  TRUE
}


# -----------------------------------------------------------------------------
# 4. Measurement parser
#    Extracts min/max for sepal, petal, labellum, column from a text block
# -----------------------------------------------------------------------------
parse_measurements <- function(block) {
  block <- normalize_dashes(block)
  result <- list()

  # Helper: extract first L×W pattern after a keyword
  extract_lxw <- function(keyword) {
    pat <- paste0(keyword, "[^;.\\n]{0,200}?(\\d+\\.?\\d*)-(\\d+\\.?\\d*)\\s*[xX\u00d7]\\s*(\\d+\\.?\\d*)-(\\d+\\.?\\d*)\\s*mm")
    m <- regmatches(block, regexpr(pat, block, perl = TRUE, ignore.case = TRUE))
    if (length(m) == 0 || m == "") return(NULL)
    nums <- as.numeric(regmatches(m, gregexpr("\\d+\\.?\\d*", m))[[1]])
    if (length(nums) < 4) return(NULL)
    list(min = nums[1], max = nums[2], w_min = nums[3], w_max = nums[4])
  }

  # Helper: extract first L-only range after keyword
  extract_l <- function(keyword) {
    pat <- paste0(keyword, "[^;.\\n]{0,120}?(\\d+\\.?\\d*)-(\\d+\\.?\\d*)\\s*mm")
    m <- regmatches(block, regexpr(pat, block, perl = TRUE, ignore.case = TRUE))
    if (length(m) == 0 || m == "") return(NULL)
    nums <- as.numeric(regmatches(m, gregexpr("\\d+\\.?\\d*", m))[[1]])
    if (length(nums) < 2) return(NULL)
    list(min = nums[1], max = nums[2])
  }

  # Sepal
  r <- extract_lxw("sepals?")
  if (!is.null(r)) {
    result$sepal_l_min <- r$min;   result$sepal_l_max <- r$max
    result$sepal_w_min <- r$w_min; result$sepal_w_max <- r$w_max
  } else {
    r <- extract_l("(?:dorsal\\s+)?sepals?")
    if (!is.null(r)) {
      result$sepal_l_min <- r$min; result$sepal_l_max <- r$max
    }
  }

  # Petal
  r <- extract_lxw("petals?")
  if (!is.null(r)) {
    result$petal_l_min <- r$min;   result$petal_l_max <- r$max
    result$petal_w_min <- r$w_min; result$petal_w_max <- r$w_max
  }

  # Labellum / lip
  r <- extract_lxw("(?:labellum|lip)")
  if (!is.null(r)) {
    result$labellum_l_min <- r$min;   result$labellum_l_max <- r$max
    result$labellum_w_min <- r$w_min; result$labellum_w_max <- r$w_max
  } else {
    r <- extract_l("(?:labellum|lip)")
    if (!is.null(r)) {
      result$labellum_l_min <- r$min; result$labellum_l_max <- r$max
    }
  }

  # Column length
  r <- extract_l("column")
  if (!is.null(r)) {
    # Plausibility check
    if (r$min >= 0.5 && r$max <= 100 && r$max > r$min) {
      result$column_l_min <- r$min; result$column_l_max <- r$max
    }
  }

  result
}


# -----------------------------------------------------------------------------
# 5. Extract species blocks from text
#    Strategy: find lines matching "Genus species Author" then collect
#    the description paragraph up to the Distribution/Ecology section
# -----------------------------------------------------------------------------
extract_from_text <- function(text) {

  lines <- strsplit(text, "\n")[[1]]
  species_data <- list()
  i <- 1

  while (i <= length(lines)) {
    line <- trimws(lines[i])

    # Species header: "Genus species Author..." — Author starts with capital
    m <- regmatches(line, regexpr(
      "^([A-Z][a-z]+ [a-z]+(?:\\s+(?:var|subsp|f)\\.\\s+[a-z]+)?)\\s+[A-Z][a-z]",
      line, perl = TRUE
    ))

    if (length(m) > 0 && m != "") {
      sp_match <- regmatches(m, regexpr("^[A-Z][a-z]+ [a-z]+", m))
      sp <- trimws(sp_match)

      if (is_valid_species(sp)) {
        # Collect description block
        block_lines <- line
        for (j in seq(i + 1, min(length(lines), i + 70))) {
          block_lines <- paste(block_lines, lines[j])
          if (grepl("Distribution\\.|Ecology\\.|DISTRIBUTION|Nota\\s*\\.", lines[j])) break
          # Stop at next species entry
          if (j > i + 5) {
            nl <- trimws(lines[j])
            nm <- regmatches(nl, regexpr(
              "^([A-Z][a-z]+ [a-z]+)\\s+[A-Z][a-z]", nl, perl = TRUE
            ))
            if (length(nm) > 0 && nm != "") {
              cand <- regmatches(nm, regexpr("^[A-Z][a-z]+ [a-z]+", nm))
              if (is_valid_species(trimws(cand)) && trimws(cand) != sp) break
            }
          }
        }

        # Only process if block contains measurement data
        if (grepl("\\d+-\\d+\\s*[xX\u00d7]\\s*\\d+-\\d+\\s*mm",
                  normalize_dashes(block_lines))) {
          parsed <- parse_measurements(block_lines)
          if (length(parsed) >= 2) {
            parsed$species_full <- sp
            parsed$source       <- "Ackerman_2014"
            species_data[[sp]]  <- parsed
          }
        }
      }
    }
    i <- i + 1
  }

  species_data
}


# -----------------------------------------------------------------------------
# 6. Process PDF parts
# -----------------------------------------------------------------------------
section("Extracting text from PDF parts")

all_species <- list()

for (pdf_path in c(PDF_PART1, PDF_PART2)) {
  if (!file.exists(pdf_path)) {
    message(">> Not found (skipping): ", basename(pdf_path))
    next
  }
  message(">> Processing: ", basename(pdf_path))
  text <- pdf_text(pdf_path) |> paste(collapse = "\n")
  extracted <- extract_from_text(text)
  message("   Species extracted: ", length(extracted))
  all_species <- c(all_species, extracted)
}

# Deduplicate — if a species appears in both parts, keep the one with more traits
deduped <- list()
for (sp in names(all_species)) {
  if (is.null(deduped[[sp]])) {
    deduped[[sp]] <- all_species[[sp]]
  } else {
    # Keep whichever has more non-NA traits
    old_n <- sum(!sapply(deduped[[sp]], is.null))
    new_n <- sum(!sapply(all_species[[sp]], is.null))
    if (new_n > old_n) deduped[[sp]] <- all_species[[sp]]
  }
}

message("\n>> Total unique species extracted: ", length(deduped))


# -----------------------------------------------------------------------------
# 7. Build output data frame
# -----------------------------------------------------------------------------
section("Building output")

trait_cols <- c("sepal_l_min", "sepal_l_max",
                "sepal_w_min", "sepal_w_max",
                "petal_l_min", "petal_l_max",
                "petal_w_min", "petal_w_max",
                "labellum_l_min", "labellum_l_max",
                "labellum_w_min", "labellum_w_max",
                "column_l_min",  "column_l_max")

rows <- map_dfr(names(deduped), function(sp) {
  d <- deduped[[sp]]
  row <- tibble(species_full = sp, source = "Ackerman_2014")
  for (tc in trait_cols) {
    row[[tc]] <- if (!is.null(d[[tc]])) d[[tc]] else NA_real_
  }
  row
})

# Coverage summary
min_cols <- c("sepal_l_min", "sepal_w_min", "petal_l_min", "petal_w_min",
              "labellum_l_min", "labellum_w_min", "column_l_min")
min_cols_present <- intersect(min_cols, names(rows))

message(">> Species with >= 1 trait: ",
        sum(rowSums(!is.na(rows[, min_cols_present])) > 0))
message(">> Species with all 7:      ",
        sum(complete.cases(rows[, min_cols_present])))

message("\n>> Trait coverage:")
tibble(
  trait       = min_cols_present,
  n_with_data = map_int(min_cols_present, ~ sum(!is.na(rows[[.x]]))),
  total       = nrow(rows)
) |>
  mutate(pct = round(n_with_data / total * 100, 1)) |>
  print()

message("\n>> Species list:")
print(rows |> select(species_full, all_of(min_cols_present)), n = Inf)


# -----------------------------------------------------------------------------
# 8. Save
# -----------------------------------------------------------------------------
write_csv(rows, PATH_OUT)
message("\n>> Measurements saved to: ", PATH_OUT)
message("\n>> 01_extract_ackerman_2014.R complete.")
message(">> Next: merge into master dataset using scripts/05_merge_traits.R")
message(">> Or load directly:")
message('>>   ackerman <- read_csv(here("pdf_extraction", "output", "by_source",')
message('>>                        "ackerman_2014_measurements.csv"))')
message(">> Next: run pdf_extraction/00_merge_pdf_sources.R to merge all PDF sources")
