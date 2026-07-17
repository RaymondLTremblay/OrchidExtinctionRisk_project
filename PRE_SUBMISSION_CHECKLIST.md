# Pre-submission checklist — EXT-2026-0015

**Manuscript:** *Inherently at Risk: Low floral morphological variability predicts conservation risk*
**Journal:** Cambridge Prisms: Extinction · **Revision due:** 22 Aug 2026
**Status (2026-07-17):** revision content complete; **MS + supplement out to co-authors for review (5-day window, ~due 22 Jul 2026)**. Zenodo deposit published.

Legend: ☐ to do · ◐ in progress · ☑ done

---

## 1. Co-author review (in progress)
- ◐ Co-authors (ALR, JDC, VMH) reviewing MS + supplement — 5-day window.
- ☐ Collect their edits/comments and integrate as tracked changes when returned.

## 2. Word count / length (BLOCKER — needs editor)
The main text is **~6,995 words** vs the **5,000-word Research Article limit** (excludes abstract, impact statement, tables, figure captions, references). Impact Statement 298 w (OK); Abstract 241 w.
- ☐ **Send the drafted word-limit extension request** to the Handling Editor / editorial office (draft ready — cites the reviewer-mandated additions).
- ☐ Once resolved: fill the title-page **"Word count: XXXX"** placeholder with the agreed number (~6,995 / ~7,000). *(If an extension is denied, trim ~2,000 words — Methods and Discussion have the most give.)*

## 3. Small text fixes still open in the MS
- ☐ Figure 1 caption: "p values" → "P-values" (italic *P*). *(split across runs — do in Word, Track Changes on)*
- ☐ Results, interaction paragraph: "showed similarly patterns" → "showed similar patterns". *(same reason)*
- ☐ Table 1: P-value column header lowercase "p" → italic "P".
- ☐ *(Optional)* Add the a priori column-vs-display prediction to the Intro hypothesis paragraph — suggested sentence already provided.
- ☐ *(Optional)* PR baseline: 0.274 (Methods/Results) vs 0.275 (Fig 2 caption) — decide whether to unify (left as-is on purpose; both defensible).

## 4. Figures & graphical abstract
- ☐ Confirm the **high-res Figure 1 & Figure 2** (600 dpi, from `regen_fig1_fig2_highres.R`) are the versions in `Figures_for_Prism/` (replace the moderate-res PNGs).
- ☐ Confirm the **canonical graphical abstract** (Variability version chosen) and retire the old `6_Graphical_extinction.jpg`.
- ☐ Figure S3 already corrected to the 10k-permutation version (p = 0.053) in both the figures folder and the supplement. ✓

## 5. Accessibility (editorial requirement E-06)
- ☐ Write **alt-text + long descriptions** for every display item: Figure 1, Figure 2, Figs S1–S6, all tables (Table 1, Tables S1–S9), and the graphical abstract.
- ☐ Fill CUP's **Accessibility Descriptions Submission Form** (.xlsx) and upload as supplementary (do not rename).
- ☐ Check figure colour-contrast minimums.

## 6. Final production (do LAST, after co-authors + all edits are final)
- ☐ Generate **clean "accept-all" versions** of MS + supplement (submit both clean and tracked-changes copies — E-07).
- ☐ Final proofread pass on the clean copies.

## 7. Data / code (Zenodo) — mostly done
- ☑ Deposit **published**: concept DOI **10.5281/zenodo.21418755**, version DOI …756.
- ☑ DOI inserted into the MS Data Availability statement and the supplement (Table S4 note).
- ☐ *(At acceptance)* Add the **article DOI** to the Zenodo record under Related works → "is supplement to".
- ☐ *(Optional)* Add the DOI to `CITATION.cff`; **rotate the GitHub PAT** embedded in `.git/config`.

## 8. Submission mechanics (ScholarOne)
- ☐ Upload: **clean MS**, **tracked-changes MS**, **supplement**, separate figure files (Fig 1, Fig 2, graphical abstract), the **Response to Reviewers** letter, and a **cover note** (include the word-limit extension request).
- ☐ Answer the **Accessible Materials** question; upload the accessibility form.
- ☐ Paste the finalised point-by-point responses into ScholarOne.

---

### Already complete (for reference)
All four major analytical asks (phylogeny, island covariate, collinearity, missingness); 10k permutation (p = 0.053); interaction models (Table S9); reference formatting + all new citations; effsize + phytools citations; R Core Team year fix; Cliff's δ signs; Abstract verbalised; Impact Statement (298 w); Figure S5 (blue-on-top, zero-bounded); Figure S3 (10k); stale appended supplement removed from the main file; end-of-article statements; Spanish resumen; Zenodo deposit + DOI.
