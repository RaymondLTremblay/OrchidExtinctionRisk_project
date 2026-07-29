# =============================================================================
# extract_distribution.R
# -----------------------------------------------------------------------------
# Derive a geographic rarity covariate (single-island endemic vs wider range)
# per species from Ackerman (2014) distribution statements, for the covariate
# analysis in R/16_covariate_island.R (Reviewer 2, R2-M04).
#
# Reproduces the validated Python extraction. Reads the two Ackerman PDF parts
# in THIS folder, parses each numbered treatment's "Distribution." sentence,
# classifies islands, and matches to the paper's 240 species. Species-name
# matching is exact + genus-alias + fuzzy, with an OPTIONAL WCVP synonym step
# (recommended) to resolve taxonomic synonyms.
#
# OUTPUT: ackerman_distribution/island_covariate.csv
#   columns: species, single_island (1/0), n_islands, mainland, match, islands
#
# USAGE:  Rscript ackerman_distribution/extract_distribution.R
# DEPS :  pdftools, stringr, dplyr, readr   (+ optional rWCVP for synonyms)
# =============================================================================
suppressPackageStartupMessages({
  library(pdftools); library(stringr); library(dplyr); library(readr)
})

# Robustly locate the PDF folder whether run via Rscript or source()d interactively.
script_dir <- {
  a <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  if (length(a)) dirname(normalizePath(sub("^--file=", "", a[1]))) else NA_character_
}
cand_dirs <- unique(stats::na.omit(c(
  script_dir, getwd(),
  file.path(getwd(), "ackerman_distribution"),
  if (!is.na(script_dir)) file.path(script_dir, "ackerman_distribution"))))

here_dir <- NA_character_
pdfs <- character(0)
for (dd in cand_dirs) {
  f <- list.files(dd, pattern = "(?i)ackerman.*part.*\\.pdf$", full.names = TRUE)
  if (length(f)) { pdfs <- f; here_dir <- dd; break }
}
stopifnot("No Ackerman part PDFs found. Put them in ackerman_distribution/." = length(pdfs) > 0)
message(">> PDF folder: ", here_dir)

# orchid_clean.csv is at <project>/data/processed/; try a couple of anchors.
CLEAN_CSV <- Filter(file.exists, c(
  file.path(dirname(here_dir), "data", "processed", "orchid_clean.csv"),
  file.path(getwd(), "data", "processed", "orchid_clean.csv")))[1]
stopifnot("orchid_clean.csv not found." = !is.na(CLEAN_CSV))

# -----------------------------------------------------------------------------
# 1. Read PDFs (reading-order text) and split into numbered treatments
# -----------------------------------------------------------------------------
# IMPORTANT: read via poppler's `pdftotext` (default = column reading order).
# pdftools::pdf_text() returns this 2-column flora side-by-side, which scrambles
# the "Distribution." lines -- do NOT use it here.
if (nchar(Sys.which("pdftotext")) == 0)
  stop("`pdftotext` (poppler) not found. Install it (macOS: `brew install poppler`).")
read_col <- function(p) {
  tf <- tempfile(fileext = ".txt")
  system2("pdftotext", c(shQuote(p), shQuote(tf)))   # default reading order
  paste(readLines(tf, warn = FALSE), collapse = "\n")
}
txt <- paste(vapply(pdfs, read_col, character(1)), collapse = "\n")

# numbered treatment header: "N. Genus species ..."
hdr <- str_match_all(txt, "(?m)^\\s*\\d+\\.\\s+([A-Z][a-z]{2,})\\s+([a-z][a-zë-]{2,})\\b")[[1]]
pos <- str_locate_all(txt, "(?m)^\\s*\\d+\\.\\s+[A-Z][a-z]{2,}\\s+[a-z][a-zë-]{2,}\\b")[[1]][, 1]

dist_re <- "Distribution\\.\\s*(.*?)(?:Ecology\\.|Discussion\\.|Conservation status\\.|Nota\\.|Phenology\\.|Etymology\\.|Illustration\\.|Representative|$)"
ack <- tibble(genus = hdr[, 2], epithet = hdr[, 3], start = pos) |>
  mutate(end = lead(start, default = nchar(txt))) |>
  mutate(dist = str_squish(str_match(str_sub(txt, start, end), dist_re)[, 2])) |>
  filter(!is.na(dist)) |>
  distinct(genus, epithet, .keep_all = TRUE)

# -----------------------------------------------------------------------------
# 2. Island classification (single-island endemic vs wider range)
# -----------------------------------------------------------------------------
LESSER <- c("Guadeloupe","Dominica","Martinique","St. Lucia","St. Vincent","Grenada",
            "Grenadines","Montserrat","Antigua","Barbuda","St. Kitts","Nevis","Anguilla",
            "Barbados","Trinidad","Tobago","Marie-Galante","Saba","St. Eustatius","St. Martin")
MAINLAND <- c("Mexico","United States","Florida","America","Belize","Guatemala","Honduras",
              "El Salvador","Nicaragua","Costa Rica","Panama","Colombia","Venezuela","Ecuador",
              "Peru","Bolivia","Brazil","Guyana","Suriname","Africa","Asia","India","China")
has <- function(d, w) str_detect(d, paste0("\\b", str_replace_all(w, "\\.", "\\\\."), "\\b"))
classify <- function(d) {
  isl <- character(0)
  if (has(d,"Cuba")) isl <- c(isl,"Cuba")
  if (has(d,"Jamaica")) isl <- c(isl,"Jamaica")
  if (has(d,"Puerto Rico")|has(d,"Vieques")|has(d,"Culebra")|has(d,"Mona")) isl <- c(isl,"PuertoRicoBank")
  if (has(d,"Hispaniola")|has(d,"Haiti")|has(d,"Dominican Republic")) isl <- c(isl,"Hispaniola")
  if (has(d,"Bahamas")) isl <- c(isl,"Bahamas")
  if (has(d,"Cayman")) isl <- c(isl,"Cayman")
  if (has(d,"Virgin Islands")|has(d,"Tortola")|has(d,"Anegada")) isl <- c(isl,"VirginIslands")
  for (L in LESSER) if (has(d,L)) isl <- c(isl, paste0("Lesser:",L))
  mainland <- any(vapply(MAINLAND, function(m) has(d,m), logical(1)))
  n <- length(unique(isl))
  list(single = as.integer(n == 1 && !mainland), n = n, mainland = as.integer(mainland),
       islands = paste(unique(isl), collapse=";"))
}
ackc <- ack |> rowwise() |>
  mutate(cl = list(classify(dist))) |>
  mutate(single_island = cl$single, n_islands = cl$n, mainland = cl$mainland,
         islands = cl$islands) |> ungroup() |>
  mutate(sp_ack = paste(genus, epithet))

# -----------------------------------------------------------------------------
# 3. Match to the paper's 240 species
# -----------------------------------------------------------------------------
paper <- read_csv(CLEAN_CSV, show_col_types = FALSE) |> distinct(species, riesgo)

# 3a. OPTIONAL (recommended) WCVP synonym resolution -- resolve both name sets to
#     accepted names and join on those. Enable if rWCVP (+ rWCVPdata) is installed,
#     or swap in this project's resolver (scripts/R/resolve_orchid_name.R).
USE_WCVP <- requireNamespace("rWCVP", quietly = TRUE)
resolve <- function(names) {
  if (!USE_WCVP) return(names)
  m <- rWCVP::wcvp_match_names(tibble(Name = names), name_col = "Name")
  ifelse(is.na(m$wcvp_accepted_name), names, m$wcvp_accepted_name)
}
paper$key <- resolve(paper$species)
ackc$key  <- resolve(ackc$sp_ack)

GENUS_ALIAS <- c(Habberia = "Habenaria", Eltropectris = "Eltroplectris")
match_one <- function(sp) {
  s <- str_squish(str_remove(sp, "\\s*\\(.*?\\)"))
  # exact on resolved key
  hit <- ackc$single_island[match(resolve(s), ackc$key)]
  if (!is.na(hit[1])) return(list(v = ackc[match(resolve(s), ackc$key), ], m = "wcvp/exact"))
  parts <- str_split(s, "\\s+")[[1]]; g <- parts[1]; e <- parts[2]
  ga <- GENUS_ALIAS[g]
  for (gg in c(g, ga)) {
    if (!is.na(gg)) {
      r <- ackc |> filter(genus == gg, epithet == e)
      if (nrow(r)) return(list(v = r[1, ], m = if (gg == g) "exact" else "alias"))
      cand <- ackc |> filter(genus == gg)
      if (nrow(cand)) {
        d <- utils::adist(e, cand$epithet)[1, ]
        if (min(d) <= 2) return(list(v = cand[which.min(d), ], m = "fuzzy_epi"))
      }
    }
  }
  NULL
}
out <- lapply(paper$species, function(sp) {
  r <- match_one(sp)
  if (is.null(r)) return(NULL)
  tibble(species = sp,
         riesgo  = paper$riesgo[paper$species == sp][1],
         single_island = r$v$single_island, n_islands = r$v$n_islands,
         mainland = r$v$mainland, match = r$m, islands = r$v$islands)
}) |> bind_rows()

readr::write_csv(out, file.path(here_dir, "island_covariate.csv"), na = "")
message(">> Matched ", nrow(out), " / ", nrow(paper), " species.  WCVP used: ", USE_WCVP)
message(">> Wrote island_covariate.csv. Unmatched species need manual/synonym review:")
message("   ", paste(setdiff(paper$species, out$species), collapse = ", "))
