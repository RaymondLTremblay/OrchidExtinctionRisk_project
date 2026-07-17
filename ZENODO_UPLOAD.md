# How to deposit this on Zenodo

This folder is packaged as `OrchidExtinctionRisk_v1.0.0.zip` (in `zenodo_deposit/`).
Follow these steps to create the record and mint a DOI.

## 1. Create the deposit
1. Sign in at https://zenodo.org (or https://sandbox.zenodo.org to rehearse first).
2. Click **New upload**.
3. Drag in `OrchidExtinctionRisk_v1.0.0.zip`.

## 2. Reserve the DOI *before* publishing
- In the **Basic information** panel, under **Digital Object Identifier**, click
  **Reserve DOI**. This gives you the final DOI immediately so you can paste it into
  the manuscript's Data Availability statement *before* the paper is accepted.
- Publishing later activates that same DOI. (Each new version gets its own DOI; the
  "Reserve DOI" concept DOI always points to the latest version.)

## 3. Metadata (copy-paste)

**Resource type:** Software

**Title:**
> OrchidExtinctionRisk: code and data for "Inherently at Risk: Low floral morphological variability predicts conservation risk" (Caribbean Orchidaceae)

**Authors (with affiliations):**
- Tremblay, Raymond L. — University of Puerto Rico, Humacao, Puerto Rico, USA
- Leon-Rodríguez, Axel — Northern Illinois University, DeKalb, Illinois, USA
- Colon-Miranda, Jose D. — University of Puerto Rico, Humacao, Puerto Rico, USA
- Melendez Hebib, Valeria — Baylor College of Medicine, Houston, Texas, USA

*(Add ORCIDs in the web form if you have them — recommended.)*

**Description:** paste the description from `.zenodo.json`, or:
> Reproducible analysis pipeline, derived data, and generated figures accompanying
> the article "Inherently at Risk: Low floral morphological variability predicts
> conservation risk" (Cambridge Prisms: Extinction). Evaluates whether reduced
> within-species floral CV predicts elevated conservation risk in Caribbean orchids
> (n = 240) using class-weighted logistic regression across m = 100 imputations,
> complete-subset BIC selection, Monte Carlo cross-validation, a permutation test,
> phylogenetic re-analysis, a single-island-endemism covariate, and collinearity and
> missingness diagnostics. Source code is MIT-licensed; data and figures are CC-BY-4.0.
> Raw measurements are derived from Ackerman (2014); the original flora is not redistributed.

**License:** Creative Commons Attribution 4.0 International (CC-BY-4.0)
*(Record-level license. The source code is additionally MIT-licensed — see `LICENSE`;
data/figures are CC-BY-4.0 — see `LICENSE-DATA.md`.)*

**Keywords:** intraspecific trait variation; floral morphology; conservation triage;
extinction risk; coefficient of variation; BIC model selection; multiple imputation;
Monte Carlo cross-validation; phylogenetic comparative methods; Orchidaceae; Caribbean

**Version:** 1.0.0

**Language:** English

## 4. Link to the article (do this at/after acceptance)
- Under **Related works**, add the article DOI once assigned, with relation
  **"is supplement to"**. (Cambridge Prisms: Extinction, manuscript EXT-2026-0015.)
- Optionally add the GitHub repository under **Related works** as
  **"is supplemented by"**: https://github.com/RaymondLTremblay/OrchidExtinctionRisk_project

## 5. Publish, then update the manuscript
- Click **Publish**.
- Copy the DOI (e.g. `10.5281/zenodo.XXXXXXX`) into the manuscript's **Data
  Availability Statement**, replacing the placeholder
  `[Zenodo DOI / GitHub URL to be inserted on acceptance]`.
- Add the same DOI to `CITATION.cff` (uncomment the `doi:` line).

## Note on GitHub (optional alternative)
Because a GitHub repo already exists, you could instead enable it in Zenodo
(Account → GitHub → toggle the repo on), then cut a GitHub **Release** — Zenodo
archives the tagged snapshot and mints the DOI automatically from `.zenodo.json`.
Either path yields a citable DOI; the ZIP upload above is self-contained and needs
no GitHub step. If you use GitHub, first remove the personal-access token embedded
in `.git/config` and rely on a credential helper instead.
