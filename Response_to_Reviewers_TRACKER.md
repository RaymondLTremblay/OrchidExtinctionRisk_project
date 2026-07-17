# Response to Reviewers — Tracker

**Manuscript:** EXT-2026-0015 — *Inherently at Risk: Low floral morphological variability predicts conservation risk*
**Journal:** Cambridge Prisms: Extinction
**Editors-in-Chief:** Prof. Barry Brook & Assoc. Prof. John Alroy
**Handling Editor:** David Roberts
**Decision:** Major revision (recommended for publication)
**Revision due:** 22-Aug-2026
**Tracker started:** 12-Jul-2026 · **Last updated:** 17-Jul-2026

---

## ▶ Resume here (as of 2026-07-17)

**This tracker is the INTERNAL working log.** The editor-facing document is `Response_to_Reviewers.docx` (clean, comprehensive) — keep it free of process notes. **The authoritative pre-submission to-do list is now `PRE_SUBMISSION_CHECKLIST.md` in the project root.**

**STATE:** Revision content is COMPLETE and validated. **MS + supplement are OUT TO CO-AUTHORS for a 5-day review** (~due 2026-07-22). Zenodo deposit is **published** (concept DOI 10.5281/zenodo.21418755) and the DOI is inserted (tracked) into the MS Data Availability statement + supplement Table S4 note.

**Done since 2026-07-13:** software-package check → **effsize (Torchiano 2020) + phytools (Revell 2012)** citations added + R Core Team ref year 2023→2026; consolidated typo/formatting pass; **stale appended supplement removed from the MAIN MS**; AICc spelled out + BIC-conservatism note (R1-M10); Abstract now states 66/240 Threatened (R1-A01); in-text name formatting (Cintrón-Berdecia, Benitez-Vieyra, Hernández-Yáñez); **Figure S5** regenerated (blue-on-top, zero-bounded); **Figure S3** regenerated to the 10k-permutation version (p=0.053) and swapped into the supplement + `Figures_for_Prism/`; **high-res Fig 1 & 2** script delivered + run (600 dpi); `Figures_for_Prism/` folder assembled; **Zenodo deposit built + published**, DOI inserted.

**Canonical numbers:** best model petal-length CV; three ΔBIC≤2 models; MCCV ROC AUC 0.578 (SD 0.061); permutation **p = 0.053 (B = 10,000)**; cost-sensitive recall 0.973; test n = 73; held-out ROC 0.551 / PR 0.334.

**OPEN before submission (see `PRE_SUBMISSION_CHECKLIST.md` for detail):**
1. Integrate co-author edits when the 5-day review returns.
2. **Word count** — main text ~6,995 w vs the 5,000-w Research Article limit. Extension-request note to the Handling Editor is DRAFTED; SEND it, then fill the title-page "Word count: XXXX" (~6,995). Fallback: trim ~2,000 w.
3. Small MS fixes (do in Word): Fig 1 caption "p values"→"P-values"; Results "showed similarly patterns"→"similar patterns"; Table 1 header "p"→italic P. Optional: a priori column prediction sentence (text provided).
4. **E-06 accessibility** — alt-text + long descriptions for all figures/tables + CUP form; colour-contrast check.
5. Confirm high-res Fig 1 & 2 in `Figures_for_Prism/`; confirm canonical graphical abstract (**Variability** chosen) + retire old `6_Graphical_extinction.jpg`.
6. FINAL: generate clean accept-all versions of MS + supplement (submit clean + tracked).
7. At acceptance: add article DOI to Zenodo Related works; rotate the GitHub PAT in `.git/config`.

**All reviewer/editor CONTENT is DONE:** R1 all; R2 all; HE phylo; E-01–E-04. Remaining is production/admin only (above).

---

## How to use this tracker

Each comment has an **ID**, a **Status** box, a short paraphrase of the comment, and a **Drafted response / action**. The drafted responses are proposals — edit them, then paste the final wording into the ScholarOne response box on submission.

Status legend: `☐` not started · `◐` in progress · `☑` done

**Two files to upload:** clean + tracked-changes manuscript. Line numbers below refer to the submitted version.

---

## A. Editorial & formatting requirements (Editorial Office)

| Status | ID | Requirement | Drafted response / action |
|---|---|---|---|
| ☑ | E-01 | Impact Statement max 300 words, **not** a repeat of abstract; plain-worded wider impact | **DONE 2026-07-13.** (1) **Placement confirmed correct:** journal order is Title page → Impact Statement → Abstract → Keywords, so the statement stays *above* the abstract (the old "below abstract" note was wrong). (2) **Length:** was 334 words (over the 300 cap); trimmed to **298** via tracked substitution of the 3 body paragraphs (accept-all → new text, reject-all → original). Plain-language, non-academic audience, not an abstract repeat, not a literature comparison — meets journal spec. (3) Heading typo fixed: "Impact Statement**s**" → "Impact Statement" (tracked). (4) "**inherently at risk**" set in bold (echoes the title). Validator: all tracked-change checks PASSED. |
| ☑ | E-02 | Graphical abstract (encouraged) | **DONE 2026-07-13 (canonical pick pending).** New standalone graphical abstract, redesigned to convey the paper's actual concept — reduced *within-species* morphological variability (**not** flower size). Two rows of individual flowers: **Species 1** = Not Threatened, individuals visibly variable (High CV); **Species 2** = Threatened, individuals only slightly variable (Low CV, small non-zero jitter). Distinct floral forms make the two species read as different taxa. Labels: title + "Species 1/2", pills, "High CV/Low CV" (minimal text). **Two versions produced** (author to pick one): `graphical_abstract_lepanthes.svg/.png` (Species 1 = Lepanthes 3-sepal star; Species 2 = Tolumnia/Oncidium dancing-lady) and `graphical_abstract_variability.svg/.png` (Species 1 = generic form; Species 2 = Oncidium). High-res PNG (2800px) + editable SVG. Replaces old `6_Graphical_extinction.jpg` (wrongly emphasised sepal-width magnitude). Upload chosen version as separate file. |
| ☑ | E-03 | References: author–year in text; 3+ authors → "Smith et al. 2013" **on all occasions**; reference list alphabetical, full article title, first **and last** pages, full journal titles | **DONE 2026-07-13.** (1) In-text: all 12 spelled-out 3-author citations converted to "*Surname* et al." (22 occurrences, tracked, roman "et al."; reference list keeps full author lists). 0 spelled 3-author cites remain in the body. (2) Reference list re-alphabetised: relocated Fritz & Purvis 2010 (→ F), Grafen 1989 (→ G), Paradis & Schliep 2019 (→ P) [all pending insertions, moved cleanly], and swapped Benitez-Vieyra 2006 before Birskis-Barros 2026. Audit now shows 0 out-of-order among 80 entries. (3) Titles/journals/pages spot-checked: full journal names, full titles, page ranges (article numbers for e-only journals: Ecol. Modelling 109526, Plants 1193, Front. Ecol. Evol. 1135316, Ecol. Monographs e70037). All new refs (Kettlewell, Schwarz 1978, Dumelle 2025, Kriebel 2020, Plos 2026, Tremblay 2005/2021, Ospina 2023, Ackerman 2025) in and correctly placed. |
| ◐ | E-04 | Required end statements: Author Contribution, Financial Support, Conflict of Interest, Ethics (if appropriate), Data Availability | **Substantially DONE 2026-07-13.** Present & in journal-required order: **Author Contribution** ✓ (RLT / VMH, JDC, ALR); **Financial Support** ✓ — reworded to CUP's prescribed no-funding sentence ("This research received no specific grant from any funding agency, commercial or not-for-profit sectors.", tracked, validated); **Conflict of Interest** ✓ ("authors declare no conflicts of interest"); **Data Availability** ✓ written (R scripts, m=100 caches, N=500 MCCV folds, tables, predictions + phylogeny; raw measurements from Ackerman 2014). **Ethics** — OMITTED by author decision (not appropriate: published floral-morphology data, no human/animal subjects). **ONLY RESIDUAL:** insert the real Zenodo DOI / GitHub URL into the Data Availability placeholder at acceptance (create Zenodo repo). |
| ☐ | E-05 | Figures as separate jpg/tiff; main text in editable format (Word/TeX) | Export Figure 1 & Figure 2 as standalone jpg/tiff (currently embedded in .docx). Submit main text as .docx. |
| ☐ | E-06 | Accessible Materials question answered; upload Accessibility Descriptions form if appropriate | **Clarified 2026-07-13 (task defined, not yet done).** CUP accessibility requirement: at submission, answer the Accessible Materials question and (recommended) supply author-written **alt-text + long descriptions** for every display item via CUP's downloadable **"Accessibility Descriptions Submission Form"** (an .xlsx; upload under supplementary material, do NOT rename). Covers Figure 1, Figure 2, Figs S1–S6, the graphical abstract, AND all tables (Table 1, Tables S1–S9 — CUP captures tables as images). Exceptions: purely decorative or fully caption-described items. Also: simple graphs must meet colour-contrast minimums. If author skips, CUP machine-generates at proof (author still responsible for accuracy). **TODO (pre-submission):** draft alt-text + long descriptions for all figures/tables, fill the form, check figure colour contrast. |
| ☐ | E-07 | Upload both clean and tracked-changes manuscript versions | Produce tracked-changes version alongside clean copy before submission. |

---

## B. Handling Editor (David Roberts)

| Status | ID | Comment | Drafted response / action |
|---|---|---|---|
| ◐ | HE-01 | Potential **phylogenetic non-independence**; take into account in revision | **Major, cross-cutting (also R2). IN PROGRESS.** Scripts written: `R/09_phylogeny.R` (OTL tree via `rotl` + taxonomy fallback + Fritz & Purvis *D*), `R/10_phylo_model_selection.R` (full 127-model BIC re-selection with `phylolm::phyloglm`), `R/11_glmm_robustness.R` (class-weighted genus random-intercept GLMM, Rubin-pooled). `R/01_data_prep.R` patched to carry taxonomy. **Signal test DONE (09_phylogeny.R):** Fritz & Purvis *D* = **0.62** on the OTL tree (233 spp; P(random)<0.001, P(Brownian)<0.001) and *D* = 0.86 on the taxonomy tree (240 spp; P(random)=0.016). Threat is significantly phylogenetically clustered → correction warranted. OTL matched 238/240 names (29 approximate); 2 unmatched (*Lepanthes selenitepala*, *Myrmecophila thomsonia minor*). **Preview (Python, genus proxy):** genus-clustered SEs do NOT inflate the trait effects (petal-length CV p 0.18→0.08), i.e. the CV signal is largely within-genus → likely survives correction. **Phylo model selection DONE (10, m=100, all fits valid):** ΔBIC≤2 set is again exactly 3 single-trait perianth-CV models (labellum-l, petal-l, sepal-l) — same structure as original. Lead trait reshuffles: labellum-length CV rises to #1 (was #3; top inclusion wBIC=0.42), petal-length CV #2 (was #1), sepal-width CV drops just outside (rank 5, ΔBIC 2.5). Interpretation: the perianth-CV *pattern* is phylogenetically robust but the single "winner" trait is not → soften petal-length-specific claims, reframe as consistent perianth-CV signal. NB: BIC not comparable across phylo/non-phylo (different scale/n); ranks only. Signs/direction still to confirm via 11. Draft response: *"We test phylogenetic signal (Fritz & Purvis D=0.62, randomness rejected p<0.001) and refit all 127 models with phylogenetic logistic regression. Three single-trait perianth-CV models remain within ΔBIC≤2, as in the original analysis; the specific best-supported trait shifts from petal- to labellum-length CV, so we reframe the result around the consistent perianth-CV signal rather than a single trait. A class-weighted genus random-effect GLMM confirms the direction (lower CV → higher risk)…"*

**GLMM robustness DONE (11, m=100, no singular fits):** Direction PRESERVED — all single-trait perianth CVs negative (petal-l −0.58, sepal-w −1.70, labellum-l −0.54); column-l positive (+0.78) in full model, reproducing original opposite-direction finding. BUT none significant once genus random intercept included (p≈0.19–0.24). Genus SD≈1.8–2.1 (ICC≈0.5–0.6 → >half of risk variance is between-genus). full7 signs unstable = collinearity (→ R2-R01). **REFINED after 13 (pglmm, phylo-RE vs genus-RE, unweighted):** the trait–risk association is **invariant to phylogenetic correction**. petal-length CV ≈ −0.47 to −0.58, p≈0.16–0.19 across ALL frameworks (ordinary, weighted genus GLMM (11), unweighted phylo-covariance RE, unweighted genus RE). Signs hold everywhere: perianth negative, column positive. Phylo-RE variance ≈ 0 (genus RE variance 0.6 unweighted = ICC≈0.15, NOT the 0.5–0.6 of weighted 11 — the weighting, not the block, drove the apparent washout). **NOTE: earlier "significance washes out under genus RE" was overstated — effects are simply weak everywhere and barely change with correction.** Final claim: "the perianth-CV → risk association is weak but robust; modelling phylogeny (continuous branch-length covariance or genus blocks) leaves coefficients essentially unchanged, so the association is NOT an artifact of phylogenetic clustering, even though threat itself is clustered (D=0.62)." Consistent with modest AUC 0.578 / perm p 0.058. Lead trait shifts petal→labellum (biologically sensible: lip = pollinator-interaction locus). **Loose end RESOLVED (12):** phyloglm α ≈ 53–55 (pinned near upper bound → phylogenetic correlation driven to floor), independently confirming 13's phylo-RE variance≈0 — NOT a boundary artifact; two estimators agree residual phylogenetic autocorrelation is negligible. Under the gentlest/most-appropriate correction (phyloglm, full imputed sample) the perianth effects are STRONGEST: sepal-width −1.96 p=0.054, petal-length −0.74 p=0.082, labellum-length −0.54 p=0.12 (all negative). **Column-length caveat:** slightly NEGATIVE and NS fit alone (−0.24, p=0.75); only positive in multi-trait models (full +0.42) → frame the column-positive claim as conditional/multi-predictor, not marginal (avoids single-trait sign-flip catch). **ANALYSIS WORKSTREAM COMPLETE.** Headline: threat clustered (D=0.62) but perianth-CV→risk robust across all frameworks; not an artifact of non-independence. Remaining: write-up only (Methods para, Discussion reframe, response text). |

---

## C. Reviewer 1

### Overall

| Status | ID | Comment | Drafted response / action |
|---|---|---|---|
| ☑ | R1-00 | Rephrase toward **active voice**; clearly state knowledge gained, interpretations, recommendations | **ADDRESSED (cumulative).** Handled through the targeted active-voice pass (2026-07-12: "We find…", "We recommend…", "We interpret these results as evidence that…") plus the specific flagged line items (I01–I03, D01, D02, D03, D04), consistent with the author's passive-by-default preference overridden where the reviewer flagged. Same resolution as R1-D00. Letter's "Overall — a more active voice" response covers it. |

### Impact Statement

| Status | ID | Comment | Drafted response / action |
|---|---|---|---|
| ☑ | R1-I01 | Identify the study system — why this location? (data-rich? high conservation priority?) then connect to broader appeal | **DONE.** Sentence added: Caribbean orchid flora as a diversity hotspot with high endemism and documented threat, **recently described in full by a single authority (uniform, single-voice basis; minimises between-source variation)** — author's key strength — before the existing transferability close. |
| ☑ | R1-I02 | Lines 12 & 15: multiple sentences starting with "This"; reword, more specific/active | **DONE.** "This study provides"→"We provide"; "This pattern is consistent"→"Such uniformity is consistent". |
| ☑ | R1-I03 | Line 23: active voice, own the framework | **DONE.** "The resulting framework"→"Our framework converts…". |

### Abstract

| Status | ID | Comment | Drafted response / action |
|---|---|---|---|
| ☑ | R1-A01 | Condense sign-direction + ROC AUC detail (fewer numbers); add interpretation; state how many threatened species; more theory on why reduced variation matters | **DONE.** Abstract rewritten verbally (no test statistics; also R2-A01), corrected to the final 3-model petal-length result, interpretation stated. |
| ☑ | R1-A02 | Spanish abstract broadens readership (positive) | **No MS change needed (2026-07-13).** Positive comment; acknowledge with thanks in the response letter. |

### Introduction

| Status | ID | Comment | Drafted response / action |
|---|---|---|---|
| ☑ | R1-N01 | Add explicit overall hypothesis + specific predictions; state a priori expectations on which traits (e.g. pollinator-attracting vs -receiving) | **DONE 2026-07-13.** Closing hypothesis+predictions paragraph inserted at end of Intro (tracked): reduced perianth-CV → higher risk prediction stated; column/reproductive-precision framed as distinct; mechanistic drivers (pollinators, plasticity) explicitly deferred to future work. |
| ☑ | R1-N02 | Line 6: specify what is responding ("species'" or "their") | **DONE 2026-07-13.** "…traits that modulate **the taxonomic lineage's** exposure, sensitivity, and capacity to respond." Also fixed adjacent "may depends"→"may depend". |
| ☑ | R1-N03 | Line 27: cite Kettlewell moth-pigmentation classic | **DONE 2026-07-13.** Kettlewell 1955 (industrial melanism) cited in ITV paragraph as a classic trait–environment selection example; reference entry added alphabetically. |

### Materials and Methods

| Status | ID | Comment | Drafted response / action |
|---|---|---|---|
| ☑ | R1-M01 | Consider targeted interaction models (not all interactions) | **DONE 2026-07-13 (`R/18_interaction_models.R` run; `output/tables/interaction_models.csv`).** Single-trait BICs reproduced canonical values (298.87/300.21/300.45 → sanity check passed). All three targeted interactions worsen BIC: petal×sepal ΔBIC +8.14 (OR 1.16, P=0.76); petal×labellum +8.36 (OR 0.84, P=0.62); sepal×labellum +7.77 (OR 0.42, P=0.60). Additive petal+sepal also worse (+3.24). No support for any interaction → confirms single-trait hierarchy/parsimony. Letter finalised. Ties to R1-R03. |
| ☑ | R1-M02 | Line 57: don't indent first paragraph after subheading (check journal style) | **DONE 2026-07-13.** First-line indent removed from the 5 first-paragraphs-after-headings (tracked pPrChange). |
| ☑ | R1-M03 | Line 59: include units (mm) | **DONE.** "(in mm)" added to the measurement list. |
| ☑ | R1-M04 | Line 62: was trait normality confirmed in QC? | **DONE.** Note added: range-based estimator assumes within-species normality; among-species CVs are right-skewed, so rank-based/class-weighted methods used downstream. |
| ☑ | R1-M05 | Line 65: report # genera / major clades, geographic range, % endemic / threatened / cosmopolitan | **DONE.** Sentence added: 80 genera across Greater Antilles + associated islands; ~one-third single-island endemics; 27.5% Threatened. |
| ☑ | R1-M06 | Line 67: state number of species excluded (~a third?) | **DONE.** "(138 Data Deficient or Not Evaluated species)" added. Also feeds R2-M02. |
| ☑ | R1-M07 | Line 71+: italicize *n* and other statistical abbreviations | **DONE 2026-07-13.** Lowercase *n* italicised (6 instances). Capital *N* (folds), *m* (imputations), *B* (perms) NOT yet italic — optional extension for full consistency. |
| ☑ | R1-M08 | Line 77: state why/what kind of missingness (e.g. MAR); cite Dumelle et al. 2025 (Ecol. Monogr.) | **DONE.** Mechanism stated (source-reporting + outcome-related); Dumelle 2025 + Rubin 1987 cited; Dumelle ref added to bibliography. See Missingness cross-cutting row. |
| ☑ | R1-M09 | Line 78: cite package/method used | **DONE** (already cited: mice + van Buuren; PMM named). |
| ☑ | R1-M10 | Line 81: define BIC before abbreviating; cite Schwarz 1978; same for AICc; note small-sample use & BIC vs AICc conservatism | **DONE.** "Bayesian Information Criterion (BIC; Schwarz 1978)" at first use; Schwarz 1978 reference ADDED to bibliography (tracked). |
| ☑ | R1-M11 | Line 87: pooled via Rubin's rules? cite | **DONE** (already cited: Rubin 1987; Barnard and Rubin 1999). |
| ☑ | R1-M12 | Line 98: stray sentences — ignore or move | **DONE 2026-07-13 (moved).** The Rubin's-rules pooling paragraph was relocated (tracked: deleted at old spot, inserted at new) to immediately follow the model-selection paragraph, so the Methods now run model-selection → Rubin's-rules pooling → Cliff's δ → phylogenetics. Groups the regression fitting with its pooling, ahead of the effect-size description. Accept→new order, reject→original. NB spotted while there: the Cliff's δ paragraph has stray "pvalues" (missing hyphen; should be *P*-values) and a trailing "‑‑" artifact — small separate cleanup, not yet fixed. |
| ☑ | R1-M13 | Line 103: add space "n = 240" | **DONE.** |
| ☑ | R1-M14 | Line 108: spell out PR AUC (Precision–Recall AUC); note ROC vs PR difference | **DONE.** Spelled out "Receiver Operating Characteristic (ROC AUC) and Precision–Recall (PR AUC) areas under the curve"; PR-vs-ROC rationale already present. |
| ☑ | R1-M15 | Line 135: cross-validation slash sits oddly high (font) | **N/A 2026-07-13.** The "70/30" slash is a plain, normally-formatted run in the source — no odd font/position. "Sits high" was a PDF font-substitution artifact in the reviewer's rendered copy; no source change needed. |
| ☑ | R1-M16 | Line 144: state R version (e.g. 4.5.x) and update year to 2026 | **DONE.** "R version 4.6.1 (R Core Team 2026)". |
| ☑ | R1-M17 | Line 144: set "mice" in small caps / distinct font to mark it as a package name | **DONE 2026-07-13.** "mice" package name set in italics (Methods sentence). |
| ◑ | R1-M18 | Line 148: where are data available? (Zenodo/Dryad/…) | Software sentence fixed to "openly archived (see Data Availability)"; Data Availability statement has repository placeholder. **DOI to be inserted at acceptance.** |

### Results

| Status | ID | Comment | Drafted response / action |
|---|---|---|---|
| ☑ | R1-R01 | Line 166: "p = 0.056" → "P-value = 0.056" | **DONE 2026-07-13.** All 23 p-values converted to spelled "P-value = …" with italic *P* (author-chosen form). |
| ☑ | R1-R02 | Line 180: use italics consistently | **DONE 2026-07-13.** Italics applied consistently to *n* and *P* across text (same pass as R01/M07). |
| ☑ | R1-R03 | Line 184: add post-hoc model with top traits (petal length × sepal width) to confirm hierarchy | **DONE 2026-07-13.** Reviewer's petal-length × sepal-width post-hoc model fitted: ΔBIC +8.14 vs best single-trait model, interaction OR = 1.16 [0.46, 2.88], P = 0.76 (non-significant). Confirms the hierarchy. Letter finalised (Results response). **MS sentence added** (tracked, end of "Model selection" subsection, refs Table S9) + **new Supplementary Table S9** (all 7 models, tracked) added to the supplement per author request. |
| ☑ | R1-R04 | Line 240: if P marginal, increase permutations to 10k | **DONE 2026-07-13.** Re-ran at B = 10,000 permutations (`R/05b`; parallelised across cores + recipes overhead removed for speed — identical results, hours not days). **Permutation p = 0.053** (was 0.058 at 1k); null mean AUC = 0.500; observed mean ROC AUC = 0.578. Just outside 0.05, so "weak but consistent, above chance" framing holds. Updated in Methods, Results, Discussion, Fig S3 caption (main + supplement, tracked & validated) + response letter. |

### Discussion

| Status | ID | Comment | Drafted response / action |
|---|---|---|---|
| ☑ | R1-D00 | Overall too passive; add clear interpretations, speculation, and how the study advances knowledge | **ADDRESSED 2026-07-13 (cumulative).** Handled through the specific flagged edits rather than a wholesale rewrite (author prefers passive by default, overridden where the reviewer flagged): D01/D02/D04 own the interpretations; the targeted active-voice pass (2026-07-12) added "We find…", "We recommend…", "We interpret these results as evidence that…"; and D03 (today) added explicit interpretation, speculation (reproductive insurance, deceptive-pollination/learning) and mechanism. Response letter should point to these as the response to the overall-voice comment. If the reviewer wants more, a fuller active-voice pass through the whole Discussion is available. |
| ☑ | R1-D01 | Line 264: own the observed pattern (uniformity = risk) | **DONE.** Opening now "We find that orchids with greater within-species variability…". |
| ☑ | R1-D02 | Line 267: "suggests" used twice; use stronger phrasing with mechanism | **DONE.** "indicates a parsimonious relationship" + "We interpret this to mean that…" (doubled "suggests" removed). |
| ☑ | R1-D03 | Line 272 (in `2_Inherently_at_Risk_Main.docx` numbering): "Petal length and sepal width" first paragraph too succinct/passive; add conceptual depth | **DONE 2026-07-13.** Paragraph reworded (tracked, restrained active voice) with explicit mechanism: within-population variability as **reproductive insurance** / sampling **pollinator preference space**; **variance-buffering / portfolio / bet-hedging** framing; and the orchid-specific **deceptive-pollination + fast pollinator learning** point (author's addition) — uniform low-CV populations are more readily learned and avoided, depressing visitation. NB: reviewer line numbers key to `2_Inherently_at_Risk_Main.docx`, not `Prism_orchid_ms_FInal.docx`. Optional: add a supporting citation for deceptive-pollination/pollinator-learning. |
| ☑ | R1-D04 | Line 280: it's your interpretation — reword, avoid starting "This" | **DONE.** "These results suggest that"→"We interpret these results as evidence that". |
| ☑ | R1-D05 | Line 285: add taxonomic authority after species name | **DONE 2026-07-13.** "*Lepanthes rupestris* **Stimson**" (authority in roman, binomial italic) at first mention. Verified authority (W.R. Stimson, 1970; PR endemic) via POWO/USDA. Whole-paper scan: *L. rupestris* is the ONLY species binomial in the body; other taxa are genus-level/illustrative (*Habenaria*, *Cyclopogon*) or higher (Drepanidinae, Orchidaceae) and do not conventionally take authorities. Genus authorities available if wanted: *Habenaria* Willd., *Cyclopogon* C.Presl. |
| ☑ | R1-D06 | Line 308: abbreviate to *L. rupestris* (already introduced, unique genus initial) | **DONE 2026-07-13.** Second mention (Column/labellum Discussion) abbreviated to *L. rupestris* (Emphasis italic preserved); first mention kept full. |
| ☑ | R1-D07 | Line 337: avoid em dash (AI-associated) | **DONE 2026-07-13.** All 5 em dashes removed and reworded with commas/parentheses (tracked). En dashes in numeric ranges left intact. |
| ☑ | R1-D08 | Line 370: expand framework toward morphometrics (shape, curvature, symmetry); cite Kriebel *Salvia* (Evolution) | **DONE 2026-07-13.** Future-work sentence added (tracked), framed per author: our approach is deliberately simple (univariate CVs of linear measurements; no 3D shape/curvature/symmetry), geometric morphometrics (Kriebel et al. 2020) would enrich understanding of floral disparity, but CV simplicity is an asset for flora-scale triage. Kriebel *Evolution* 74, 1335–1355 reference added (alphabetical, between Kettlewell and Kuhn; *Salvia* italic). |

---

## D. Reviewer 2

| Status | ID | Comment | Drafted response / action |
|---|---|---|---|
| ☑ | R2-A01 | Abstract: don't quote test statistics; give verbal description | **DONE** (via R1-A01). Abstract rewritten verbally, no test statistics. |
| ☑ | R2-N01 | Introduction: ground rationale more firmly in **real conservation decision-making**, or reframe as understanding the ecology of species decline (not direct planning) | **DONE 2026-07-13 (author chose path a: decision-making context).** New Intro paragraph inserted (tracked) after the Caribbean-orchid system paragraph, before the hypothesis: describes the practical prioritisation context (many spp lack formal IUCN assessment; assessment constrained by expert time, funding, access; decisions shaped by cost/feasibility/institutional opportunity), positions the trait screen as "one input among many rather than a determination of threat status," notes it does not incorporate economic/logistical/political considerations and complements not replaces assessment, and closes on the cost-asymmetry rationale. Toned-down triage language, honest caveats. |
| ☑ | R2-M01 | Line 65: advantage of collapsing IUCN categories to binary? loses information | **DONE 2026-07-13 (author: sparsity; numbers verified).** Justification added to Methods (tracked), grounded in the real category counts from `data/old_raw/Orchid_variation_extinction_unbias_2025_12.csv` (`categoria_riesgo`, Caribbean n=378): Threatened concentrated in Endangered (~53), Vulnerable only 5, remaining categories (CR/NT/EW/EX) fewer still → too few per class for a stable ordinal/multinomial fit; binary matches the triage aim; finer resolution needs larger cross-regional/cross-taxon data (future work). **No ordinal sensitivity analysis run** — the letter's earlier "direction unchanged under an ordinal check" claim was removed. |
| ☑ | R2-M02 | Line 67: discuss implications of excluding DD/NE species; what proportion? DD/NE often more threatened | **DONE 2026-07-13.** Caveat sentence added (tracked) after the exclusion statement: 138 excluded ≈ one-third of species with compiled floral data (240 retained + 138 excluded); DD/NE taxa disproportionately likely to prove threatened once assessed, so true prevalence probably higher and restricting to assessed species is conservative for the trait–risk association; and these unassessed species are exactly what the screen targets. Optional supporting cite (e.g. Borgelt et al. 2022, Comms Biol) not yet added — offered. |
| ◐ | R2-M03 | **Statistical modelling: phylogenetic non-independence / pseudoreplication** (e.g. threatened species clustered in one genus) | **Major — same as HE-01. IN PROGRESS (see HE-01).** Genus clustering quantified: 80 genera, 5 hold 50% of threatened; per-genus threat rate 0% (*Vanilla, Cranichis, Dichaea*) to 77–83% (*Lepanthes, Lepanthopsis*). Not the extreme "95% in one genus," but real structure — now modelled via phyloglm + genus GLMM. |
| ☑ | R2-M04 | **No covariates**: floral-trait associations could be incidental to other traits or geographic factors (island vs continent, island size, deforestation) | **DONE — positive result.** Added single-island endemism covariate (from Ackerman distribution). Perianth-CV effect survives + strengthens controlling for range (petal-l p=0.017, sepal-w p=0.042, labellum-l p=0.021; island OR 23–33). Not confounded by geography. Manuscript upgraded + Table S8 + response. See E-list Add covariates. |
| ☑ | R2-M05 | Line 76: 57–73% missingness very high — can MI be trusted? Provide reassurance | **DONE.** (1) "57–73%" corrected to **13–54%** (median ~34%; matches Table 1) in Methods, 3× tracked. (2) Robustness: focal-trait OR < 1 under primary / outcome-included / complete-case; outcome-included stronger (petal-l 0.597→0.565, p 0.058→0.041) → conservative not inflated (Table S7). (3) Observed-vs-imputed figure (Figure S5). Missingness-by-group (Table S6). Response written. |
| ☑ | R2-M06 | Line 130: why a threshold treating FN and FP as equally costly when FN is costlier? | **DONE 2026-07-13.** Clause added (tracked) to the Youden's J description in Methods: "and is included only as a neutral, cost-agnostic reference because in conservation triage a missed Threatened species is far costlier than an unnecessary assessment." Cost-sensitive 5:1 rule remains the recommended operational threshold. |
| ☐ | R2-M07 | Line 148: make code + data freely available (Zenodo/GitHub best practice) | Deposit code + data; add DOI. Single action with E-04 / R1-M18. |
| ☑ | R2-R01 | Lines 160–161: likely **collinearity** among floral traits — test it; single-trait models may win because predictors are collinear; matters for the L267–268 biological conclusion | **DONE (`R/14_collinearity.R`).** CVs are strongly right-skewed / non-normal (skew +1.5 to +6.2, Shapiro p<0.001) → **Spearman** used (consistent with the labellum Spearman already in Discussion). Collinearity moderate: max |rs| = 0.81; all VIF < 5 (linear max 4.79, rank-based max 4.80). No pair hit the |r| ≥ 0.90 filter. Tracked edits applied: Methods sentence, Results sentence, Discussion softening of the "independent biological information" claim (L267–268) → "signal broadly distributed across correlated perianth traits." Supplement Table S5 (Spearman, lower triangle) + Figure S4 (heatmap, `Figure_S4_correlation_heatmap.jpg`). Response written. Ties to R1-D02. |
| ☑ | R2-D01 | Lines 276–277: conclusion needs evidence that pollination rates limit recruitment / low population growth | **DONE 2026-07-13 (author-supplied ref).** Added to the reproductive-mechanism (D03) paragraph: orchids are primarily pollination-limited, fruit set low and pollinator-dependent, reproductive success highly skewed among individuals and years (**Tremblay, Ackerman, Zimmerman & Calvo 2005**, *Biol. J. Linn. Soc.* 84, 1–54, doi:10.1111/j.1095-8312.2004.00400.x — added to refs, alphabetical among Tremblay entries). Author's caveat woven in: recruitment is haphazard/stochastic in orchids, so the floral-variability→persistence link is framed as probabilistic rather than deterministic. **+3 more author-supplied demography refs added** (rarely-observed transitions, transient dynamics, persistent instability): Tremblay, Tyre, Pérez & Ackerman 2021 (*Ecol. Modelling* 447, 109526); Ospina-Calderón, Tremblay, Torres & Flanagan 2023 (*Front. Ecol. Evol.* 11, 1135316); Ackerman, Tremblay, Arias, Zotz, Sharma, Salazar & Kaur 2025 (*Plants* 14, 1193). All placed alphabetically, journal italic/volume bold/DOI. |

---

## E. Cross-cutting themes (address once, reference everywhere)

| Status | Theme | Covers | Plan |
|---|---|---|---|
| ☑ | **Phylogenetic non-independence** | HE-01, R2-M03 | DONE. Analyses run (09–13); manuscript, supplement, and response written and applied as anonymous tracked changes. Files: `Prism_orchid_ms_TRACKED_phylo.docx` (Abstract sentence, Methods subsection, Results subsection, Discussion para, Data Availability, R version → 4.6.1, phylo package citations), `5_Inherently_at_risk_suppl_TRACKED_phylo.docx` (new phylo section + Tables S2–S4). (The standalone `Response_to_Editor_phylo.docx` was RETIRED 2026-07-13 → `archive/`; the phylo response now lives in the Handling Editor section of the comprehensive `Response_to_Reviewers`.) Cliff's δ sign convention STANDARDISED (decision 2026-07-12): negative δ = lower CV in Threatened (H1-consistent); Methods word corrected (Positive→Negative) and all 7 Table 1 δ values sign-flipped as tracked changes; anonymous comment updated to note resolution. Convention recorded in new `CLAUDE.md`. **10 new references ADDED** to the bibliography as tracked changes, alphabetically placed, journal style (details web-verified): Bates et al. 2015, Fritz & Purvis 2010, Grafen 1989, Hinchliff et al. 2015, Ho & Ané 2014, Ives & Helmus 2011, Li et al. 2020, Michonneau et al. 2016, Orme et al. 2018, Paradis & Schliep 2019. Still needs: Zenodo DOI at acceptance, and clean (accept-all) versions before submission. |
| ☑ | **Add covariates** | R2-M04 | **DONE — upgraded to a positive result (2026-07-12).** Single-island endemism derived from Ackerman distribution text (`ackerman_distribution/extract_distribution.R` + `island_covariate.csv`, 227/240 matched, expert-validated names). Island endemism strongly predicts threat (single 72% vs multi 7%). **Key result (canonical, `R/16_covariate_island.R`, imputed/Rubin): perianth-CV effect SURVIVES and STRENGTHENS controlling for island** — petal-l OR 0.61→0.33 (p=0.017), sepal-w →0.39 (p=0.042), labellum-l →0.44 (p=0.021); column null; island OR 23–33. Manuscript UPGRADED (tracked): limitation paragraph replaced with positive result, Methods "Geographic covariate" subsection, Results "Geographic range and floral variability" subsection, Supplement Table S8, R2-M04 response rewritten. Residual limitation (island area/deforestation unavailable) retained. |
| ☑ | **Collinearity of predictors** | R2-R01, R1-D02, R1-M01/R1-R03 | **DONE.** `R/14_collinearity.R`. CVs non-normal → **Spearman** (max \|rs\|=0.81); all VIF < 5 (linear 4.79, rank 4.80). Tracked: Methods sentence, Results sentence, Discussion softened ("independent biological information" → distributed perianth-CV signal). Supplement Table S5 (Spearman, lower triangle) + Figure S4 heatmap. Response written. Convention in CLAUDE.md. |
| ☑ | **Missingness justification** | R1-M08, R2-M05 | **DONE.** `R/15_missingness.R`. Manuscript: "57–73%" corrected to "13–54%" (3×, tracked); mechanism + robustness sentences added; Dumelle 2025 reference inserted. Supplement: Table S6 (missingness by group), Table S7 (robustness ORs across primary/outcome-included/complete-case), Figure S5 caption (`Figure_S5_observed_vs_imputed.jpg`). Response written. Finding: OR<1 in all cells, outcome-included stronger → estimates conservative. |
| ☐ | **Data/code availability** | E-04, R1-M18, R2-M07 | Zenodo/GitHub deposit + DOI + Data Availability statement. |
| ☑ | **Active-voice / interpretation rewrite (targeted)** | R1-00, R1-I02/I03, R1-D01/D02 | **DONE (targeted "just when needed", 2026-07-12).** 6 tracked swaps at R1-flagged spots only, preserving passive voice elsewhere (author preference): Impact "This study provides"→"We provide", "This pattern is consistent"→"Such uniformity is consistent", "The resulting framework"→"Our framework"; Discussion opening owned ("We find that orchids…"), doubled "suggests" removed ("indicates a parsimonious relationship" + "This suggests that"→"We interpret this to mean that"). Note: R1-D03 (line 272, expand conceptual depth) is content-expansion, not voice — left as optional. **+3 high-impact active edits (2026-07-12):** Abstract methods ("regressions were fitted…were conducted"→"We fitted…and conducted"); recommendation ("the cost-sensitive rule is recommended"→"We recommend the cost-sensitive rule"); Discussion interpretation ("These results suggest that"→"We interpret these results as evidence that"). Read confirmed the manuscript is otherwise already fairly direct; remaining passives are legitimate (Methods, background, mechanistic hypotheses). |
| ☐ | **Conservation framing** | R2-N01 | Decide reframe vs. deeper decision-making context (needs author decision). |
| ☑ | **Reference formatting + new citations** | E-03, R1-N03, R1-M10, R1-M11, R1-D08 | **DONE 2026-07-13.** All new refs added (phylo refs, Dumelle 2025, Kettlewell 1955, Plos 2026, Kriebel 2020, Tremblay 2005/2021, Ospina 2023, Ackerman 2025; Schwarz 1978 & Rubin 1987 present). E-03 pass complete: in-text 3-author → et al.; reference list re-alphabetised (0 out-of-order among 80). See E-03 row. |

### Notes on Section E

**Design note (frequentist by design).** The analysis is intentionally frequentist end-to-end (class-weighted logistic, MICE, BIC/AICc selection, MCCV, permutation test); no Bayesian modelling was used. A Bayesian phylogenetic GLMM (`brms` or `MCMCglmm`) is held in reserve should a reviewer press on the phylogenetic modelling.

**Abstract ↔ Results inconsistency — RESOLVED (2026-07-12).** `05b` re-run confirmed canonical values: best model petal-length CV; three single-trait models in ΔBIC ≤ 2 (weights 0.509/0.26/0.231); MCCV ROC AUC 0.578, PR 0.349, permutation p ≈ 0.058; cost-sensitive recall 0.973; test n = 73; held-out ROC 0.551 / PR 0.334. The stale Abstract ("one model, sepal-width", ROC 0.522/PR 0.741/n 118) was **corrected as tracked changes** — and, per Reviewer 2 (verbal abstract, no test statistics), rewritten **verbally** (single-trait models, petal-length best supported; discrimination "modest but consistently above chance"; triage flags nearly all Threatened) with the numbers kept in the Results. Supplement held-out figures corrected to n = 73 / ROC 0.551 / PR 0.334 (intro + Figure S3 caption).

---

## F. New references to add

| Status | Citation (verify full details) | Prompted by |
|---|---|---|
| ☑ | Kettlewell HBD (1955) Selection experiments on industrial melanism in the Lepidoptera. *Heredity* 9, 323–342. doi:10.1038/hdy.1955.36 — **added 2026-07-13** | R1-N03 |
| ☑ | Plos C, Hornick T, Dunker S, Sporbert M, Jakubka D, Nordt B, Lenk A, Walther F, Hensen I and Römermann C (2026) Interspecific phenological variation in herbaceous species is more strongly reflected in vegetative traits than in floral traits. *Journal of Ecology* 114, e70370. — **editor-suggested, added 2026-07-13** | Editor |
| ☐ | Schwarz, G. (1978). Estimating the dimension of a model. *Annals of Statistics*, 6, 461–464 | R1-M10 |
| ☐ | Rubin, D. B. (1987). *Multiple Imputation for Nonresponse in Surveys* | R1-M11 |
| ☐ | Dumelle et al. (2025). Missing data in ecology: syntheses, clarifications, and considerations. *Ecological Monographs* | R1-M08, R2-M05 |
| ☑ | Kriebel R, Drew BT, González-Gallegos JG, Celep F, Heeg L, Mahdjoub MM and Sytsma KJ (2020) …floral disparity in *Salvia* (Lamiaceae)… *Evolution* 74, 1335–1355. doi:10.1111/evo.14030 — **added 2026-07-13** | R1-D08 |

---

## G. Suggested work order

1. **Analyses first** (drive most text): phylogenetic control (E-theme 1) → covariates (E-theme 2) → collinearity/VIF (E-theme 3) → 10k permutations (R1-R04) → interaction/post-hoc (R1-R03) → missingness diagnostics (E-theme 4).
2. **Deposit data/code**, get DOI (E-theme 5).
3. **Rewrites**: conservation framing decision (R2-N01) → active-voice pass on Impact/Intro/Discussion (E-theme 6).
4. **Line-level edits**: methods/results/discussion typographic and wording fixes.
5. **References**: reformat + add new (E-theme 8).
6. **Formatting/admin**: end statements, Impact Statement placement, figures as jpg/tiff, accessibility form, graphical abstract.
7. **Produce clean + tracked-changes versions**; paste finalised responses into ScholarOne.
