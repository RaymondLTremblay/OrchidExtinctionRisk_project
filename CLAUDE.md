# CLAUDE.md — project conventions (read first)

Project: **OrchidExtinctionRisk** — "Inherently at Risk: Low floral morphological variability predicts conservation risk" (Caribbean orchids, n = 240). Under major revision at *Cambridge Prisms: Extinction* (EXT-2026-0015; revision due 2026-08-22).

## Conventions and decisions

### Cliff's δ sign convention (DECIDED 2026-07-12)
**Negative δ = lower CV in Threatened species = consistent with H1** (reduced within-species variability → higher extinction risk). **Positive δ = higher CV in Threatened species.**

- This is the convention used by the Results text and the Table 1 caption. Apply it **consistently** across Methods, Table 1, Table captions, and Results.
- Known issue being fixed: the Methods sentence previously read "Positive δ indicates lower CV in Threatened" (wrong — should be "Negative"), and Table 1's δ values were sign-flipped relative to the Results text. Both corrected in the tracked revision.
- Sanity check for any δ value: if the Threatened median CV < Not-Threatened median CV, δ must be **negative**. (e.g., sepal width 0.207 < 0.278 → δ = −0.188.) Column length is the exception (Threatened CV higher) → δ positive (+0.009).
- Note: Table 3 uses **odds ratios** (OR < 1 = reduced CV → higher risk), a separate convention — do not conflate with Cliff's δ.

### Correlations use Spearman (DECIDED 2026-07-12)
The seven floral CVs are strongly right-skewed and non-normal (skewness +1.5 to +6.2; all Shapiro-Wilk p < 0.001), so they are not bivariate normal. Use **Spearman rank correlations** (not Pearson) for any correlation among predictors — this is also consistent with the Spearman coefficient already reported for the labellum pair in the Discussion. Collinearity result: max |rs| = 0.81, all VIF < 5 (linear 4.79, rank-based 4.80); pipeline collinearity filter is |r| ≥ 0.90. See `R/14_collinearity.R`.

### Writing voice
Default to **passive/impersonal** (author's preference). Override only when a venue/reviewer requests active voice — e.g. Reviewer 1 for this submission asked for active/first-person, so revision inserts use restrained active voice. Avoid em dashes (Reviewer 1, comment R1-D07).

### Statistical approach
Intentionally **frequentist** end-to-end (class-weighted logistic, MICE m=100, BIC/AICc complete-subset selection, MCCV, permutation test). A Bayesian phylogenetic GLMM (brms/MCMCglmm) is held in reserve only if a reviewer presses on phylo modelling.

## Analysis pipeline
R scripts in `R/`, run in order. `00_config.R` holds all constants (SEED, LOCATIONS_KEEP = Caribbean, trait list, thresholds). Phylogenetic re-analysis: `09_phylogeny.R` → `10_phylo_model_selection.R` → `11_glmm_robustness.R` → `12_phylo_coefficients.R` → `13_pglmm_phylo_mixed.R`. Re-running `01` does NOT change the train/test split or imputations.

## Revision tracking
Full reviewer-response status in `Response_to_Reviewers_TRACKER.md` (internal working log; see its "Resume here" block at the top). Tracked-changes deliverables use **anonymous** author attribution.

### Deliverable files (tracked changes unless noted)
- `Prism_orchid_ms_TRACKED_phylo.docx` — main manuscript (all edits so far).
- `5_Inherently_at_risk_suppl_TRACKED_phylo.docx` — supplement (Tables S2–S8, Figs S4–S5).
- `Response_to_Reviewers.docx` (+ `.md`) — **clean, comprehensive editor-facing letter** (every comment, incl. Handling Editor section). This is the ONLY response document sent to the editor. Keep free of internal notes.
- `Response_to_Reviewers_TRACKER.md` — **internal working log only** (not for submission).
- ~~`Response_to_Editor_phylo.docx`~~ — RETIRED 2026-07-13 (duplicated the phylo content now in the comprehensive letter). Moved to `archive/Response_to_Editor_phylo_SUPERSEDED.docx`.
- Figures (separate files): `Figure_S4_correlation_heatmap.jpg`, `Figure_S5_observed_vs_imputed.jpg`.
- Graphical abstract (standalone; concept = **within-species variability, not flower size**): two candidate versions — `graphical_abstract_lepanthes.svg/.png` (Species 1 = Lepanthes; Species 2 = Tolumnia/Oncidium) and `graphical_abstract_variability.svg/.png` (Species 1 = generic; Species 2 = Oncidium). Both label Species 1 (Not Threatened, High CV, variable individuals) vs Species 2 (Threatened, Low CV, slightly variable). Editable SVG + 2800px PNG. **Author to pick canonical**, then retire the other and the old size-based `6_Graphical_extinction.jpg`. Generator scripts live in the scratch outputs (`gen_ga_lep.py`, `gen_ga_rows.py`, cairosvg → PNG).
- New R scripts: `R/09`–`R/13` (phylogeny), `R/14_collinearity.R`, `R/15_missingness.R`, `R/16_covariate_island.R`; `ackerman_distribution/` (island covariate: `extract_distribution.R`, `probe_distribution.R`, validated `island_covariate.csv`).

### Progress as of 2026-07-12 (session end)
DONE (tracked): phylogenetic non-independence (HE-01, R2-M03); collinearity/Spearman (R2-R01); missingness (R1-M08, R2-M05, incl. "57–73%"→"13–54%" correction); **covariates — positive result** (R2-M04: single-island endemism; perianth-CV survives+strengthens controlling for range); Cliff's δ sign fix; Abstract reconciled to the canonical 3-model petal-length result AND rewritten verbally (R1-A01, R2-A01); active-voice targeted pass; Reviewer 1 items I01–I03, M03–M06, M08–M11, M13, M14, M16, D01, D02, D04; 11 new refs added (10 phylo + Schwarz 1978; Dumelle 2025).

OPEN (next session): R1 content — N01 (hypothesis+predictions para), N03 (Kettlewell cite), D03 (expand para), D08 (morphometrics + Kriebel cite), D05 (taxonomic authority), D06 (abbreviate *L. rupestris*), N02 (line-6 subject); R1 formatting — M02 (indent), M07 (italicise *n*/*p*), M15 (slash), M17 (style "mice"), R01/R02 (p→P-value/italics), D07 (remove em dashes — doable as tracked); R1 analysis — M01+R03 (interaction/post-hoc models), R04 (10k permutations — 05b currently B=1000); M12 (author to identify "stray sentences"). Also: R2-N01 conservation-framing decision (needs author); Data/code DOI at acceptance; generate clean accept-all versions before submission; canonical numbers confirmed by `05b` re-run (petal-length top, MCCV ROC 0.578, recall 0.973).

### Progress as of 2026-07-13 (session end)
Full detail in `Response_to_Reviewers_TRACKER.md` ("Next session — open items") and memory `prism-revision-status.md`. DONE this session: all remaining R1 content/formatting (N01–N03, D01–D08, M02/M07/M12/M15/M17, R01/R02), M01+R03 interaction models (+Table S9), R2 items, editor's Plos 2026 cite, Fig S6; **E-01** (Impact Statement trimmed 334→298 words, tracked; placement confirmed correct = above Abstract per journal section order; heading "Impact Statements"→"Impact Statement"; "inherently at risk" bolded); **E-02** (new concept-correct graphical abstract, two versions, Species 1/2 + High/Low CV, Species 2 given small non-zero variation); **E-03** (in-text et al. + reference re-alphabetisation); **E-04** (end statements checked — Financial Support reworded to CUP's standard no-funding sentence, tracked; Ethics omitted as not applicable; Data Availability has Zenodo placeholder); **E-06 clarified** (accessibility alt-text/descriptions form — task defined, not yet done); Spanish Resumen reconciled + Abstract reordered; `Response_to_Editor_phylo.docx` retired. **STILL OPEN:** R04 (10k permutation run — author's machine), pick canonical graphical abstract, E-05 (figures as jpg/tiff), E-06 (write accessibility descriptions), acceptance admin (Zenodo DOI + clean accept-all versions).

### Progress as of 2026-07-17 (session end)
Revision content COMPLETE; **MS + supplement out to co-authors for a 5-day review** (~due 2026-07-22). See `PRE_SUBMISSION_CHECKLIST.md` (authoritative to-do) and memory `prism-revision-status.md`. DONE this session: effsize (Torchiano 2020) + phytools (Revell 2012) citations + R Core Team year 2023→2026; consolidated typo/formatting pass; **removed the stale appended supplement from the main MS**; AICc note (R1-M10); Abstract states 66/240 Threatened (R1-A01); in-text name-format fixes; **Figure S5** regenerated (blue-on-top, zero-bounded); **Figure S3** regenerated to the 10k version (p=0.053) + swapped into supplement/figures folder; high-res Fig 1 & 2 (600 dpi, `regen_fig1_fig2_highres.R`); `Figures_for_Prism/` assembled; **Zenodo deposit built + PUBLISHED** (concept DOI 10.5281/zenodo.21418755) with README/LICENSE/CC-BY-4.0/.zenodo.json/CITATION.cff at root; **DOI inserted** (tracked) into MS Data Availability + supplement Table S4 note. **STILL OPEN:** co-author edits; word-count/extension (main text ~6,995 w vs 5,000 limit — extension note DRAFTED, send it, then fill "Word count: XXXX"); 3 small Word-only fixes (Fig 1 "p values", "similarly patterns", Table 1 "p" header); E-06 accessibility; confirm high-res Fig 1&2 + canonical graphical abstract (Variability) + retire `6_Graphical_extinction.jpg`; clean accept-all versions at the end; article DOI to Zenodo + rotate GitHub PAT at acceptance.
