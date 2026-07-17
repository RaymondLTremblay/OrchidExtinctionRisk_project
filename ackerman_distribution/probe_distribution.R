# =============================================================================
# probe_distribution.R   (diagnostic / read-only; self-contained)
# -----------------------------------------------------------------------------
# PURPOSE: Sample the DISTRIBUTION-section text from Ackerman (2014) so we can
#          design a parser that derives per-species island occupancy (single- vs
#          multi-island) as a geographic covariate for this paper (Reviewer 2).
#
# SELF-CONTAINED: expects the two Ackerman PDF parts to live in THIS folder
#   (ackerman_distribution/). It reads them, finds "Distribution" header lines,
#   and prints the following text; also writes snippets to
#   ackerman_distribution/ackerman_distribution_probe.csv (na = "").
#   It modifies nothing else.
#
# SETUP (one time): copy these two files into this folder:
#     Ackerman_2014_part1.pdf
#     Ackerman_2014_part2.pdf
#   (any filenames matching  *ackerman*part*.pdf  are picked up automatically.)
#
# USAGE:  Rscript ackerman_distribution/probe_distribution.R
# =============================================================================
suppressPackageStartupMessages({
  library(pdftools); library(stringr); library(readr); library(tibble)
})

# --- locate this script's own directory, then find the PDFs there -------------
args <- commandArgs(FALSE)
farg <- grep("^--file=", args, value = TRUE)
script_dir <- if (length(farg)) dirname(normalizePath(sub("^--file=", "", farg[1]))) else getwd()

pdfs <- list.files(script_dir, pattern = "(?i)ackerman.*part.*\\.pdf$", full.names = TRUE)
if (length(pdfs) == 0)  # also try the working directory
  pdfs <- list.files(getwd(), pattern = "(?i)ackerman.*part.*\\.pdf$", full.names = TRUE)
if (length(pdfs) == 0) {
  stop("No Ackerman PDF found. Copy Ackerman_2014_part1.pdf and _part2.pdf into:\n  ",
       script_dir)
}
message(">> Reading: ", paste(basename(pdfs), collapse = ", "))

txt   <- paste(unlist(lapply(pdfs, pdf_text)), collapse = "\n")
lines <- str_split(txt, "\n")[[1]]

# --- find "Distribution" header lines and capture the following text ----------
idx <- grep("Distribution[.:]|DISTRIBUTION", lines)
message(">> Found ", length(idx), " 'Distribution' header lines.\n")

snip <- function(k) {
  blk <- paste(lines[k:min(length(lines), k + 3)], collapse = " ")
  blk <- str_squish(blk)
  blk <- str_replace(blk,
    "(Ecology|Illustration|Habitat|Type|Phenology|Nota|Etymology|Discussion)\\..*$", "")
  str_squish(blk)
}
probe <- tibble(line_no = idx, snippet = vapply(idx, snip, character(1)))
readr::write_csv(probe, file.path(script_dir, "ackerman_distribution_probe.csv"), na = "")

cat("\n===== FIRST 25 DISTRIBUTION SNIPPETS (paste these back) =====\n\n")
for (i in seq_len(min(25, nrow(probe))))
  cat(sprintf("[%02d] %s\n\n", i, substr(probe$snippet[i], 1, 300)))
cat("===== full set saved to ackerman_distribution/ackerman_distribution_probe.csv =====\n")
