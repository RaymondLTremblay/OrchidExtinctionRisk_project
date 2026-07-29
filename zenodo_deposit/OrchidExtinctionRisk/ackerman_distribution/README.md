# Ackerman distribution extraction (geographic covariate)

Self-contained workspace for deriving a **geographic covariate** (single- vs
multiple-island occupancy) per species from Ackerman (2014), *Orchid Flora of
the Greater Antilles*, to address Reviewer 2's covariate request (R2-M04).

Kept here so the work does not have to move between projects. The extraction
logic is copied/adapted from the sibling `Scrapping_morphology_Orchids` project.

## One-time setup

Copy the two Ackerman PDF parts into this folder (they live on the external
`OrchidArchive` volume, which the assistant cannot reach):

```
ackerman_distribution/
  Ackerman_2014_part1.pdf
  Ackerman_2014_part2.pdf
```

Any filenames matching `*ackerman*part*.pdf` are picked up automatically.

## Steps

1. **Probe the format** (read-only; run this first):
   ```
   Rscript ackerman_distribution/probe_distribution.R
   ```
   Paste the 25 printed snippets back to the assistant so the island parser can
   be calibrated to how Ackerman actually phrases distributions. Full set is
   saved to `ackerman_distribution_probe.csv`.

2. **Extract distribution** (`extract_distribution.R`, to be written after the
   probe): outputs, per species, the island list -> `n_islands`,
   `single_island` (endemic) vs `multi_island`.

3. **Covariate refit** (in the main pipeline): add single-vs-multiple-island to
   the focal models and check the perianth-CV effect persists -> upgrades the
   R2-M04 response from a limitation to a covariate-adjusted result.

## Files

- `probe_distribution.R` — format probe (self-contained; reads PDFs in this folder).
- `01_extract_ackerman_2014_REFERENCE.R` — the original morphology extractor,
  copied from the scraping project for reference (species segmentation + parser
  patterns to reuse). Not run directly here.

## Notes

- No Zotero step needed: Ackerman is already the backbone source; we are only
  reading more of an existing PDF, not adding a new one.
- Dependencies: `pdftools`, `stringr`, `readr`, `tibble`.
