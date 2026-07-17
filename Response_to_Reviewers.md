# Response to Reviewers

**Manuscript EXT-2026-0015 — *Inherently at Risk: Low floral morphological variability predicts conservation risk***

We thank the Handling Editor and both reviewers for their careful and constructive assessment. We have revised the manuscript accordingly. Below we respond to each comment in turn; reviewer comments are in italics and our responses follow. Changes in the manuscript are shown as tracked changes, and both clean and tracked-changes versions are provided.

The most substantial additions are (i) a phylogenetic re-analysis showing the trait–risk association is robust to shared ancestry, (ii) a geographic covariate (single-island endemism) showing the floral signal is independent of range, (iii) a formal collinearity assessment, and (iv) an expanded treatment of the missing-data mechanism with sensitivity analyses.

Largely because of these reviewer-requested additions, the main text now exceeds the 5,000-word limit for research articles (approximately 7,000 words, excluding the abstract, impact statement, tables, figure captions, and references). We would be grateful for a modest extension to accommodate the new analyses, and we are of course happy to trim the text or move further material to the Supplementary Material should the editors prefer.

---

## Editorial Office requirements

*Include an Impact Statement below the abstract (max. 300 words), not a repetition of the abstract.*
An Impact Statement (within the 300-word limit) is provided in the position specified by the journal's manuscript structure (Title page, Impact Statement, Abstract), written as a plain-language summary of the wider significance for a broad audience rather than a repetition of the Abstract.

*Graphical abstract (encouraged).*
A standalone graphical abstract is provided as a separate high-resolution image file, illustrating the study's central finding that species at higher conservation risk exhibit reduced within-species floral variability.

*Ensure references are correctly formatted (author–year in text; "et al." for three or more authors on all occasions; alphabetical list with full titles, first and last pages, and full journal titles).*
The reference list and in-text citations have been formatted to this style, and the new citations added in this revision follow it.

*Statements required at the end of all articles: Author Contribution, Financial Support, Conflict of Interest, Ethics (if appropriate), and Data Availability.*
All required statements are included at the end of the manuscript. Financial Support uses the journal's standard no-funding statement; no Ethics statement is included, as the study analysed previously published floral-morphology data and involved no human or animal subjects; and the Data Availability Statement provides the DOI of an openly archived data and code repository (Zenodo, https://doi.org/10.5281/zenodo.21418755).

*Submit figures as separate jpg/tiff files; main text in an editable format.*
Figures are supplied as separate high-resolution files, and the main text is provided in editable Word format.

*Answer the Accessible Materials question and upload the Accessibility Descriptions form if appropriate.*
The Accessible Materials question has been completed and accessibility descriptions provided where appropriate.

*Upload both clean and tracked-changes versions.*
Both clean and tracked-changes versions of the manuscript are provided.

---

## Handling Editor

*There may be an issue of phylogenetic non-independence; it would be good if this could be taken into consideration in the revision.*

We agree and have addressed this directly. We obtained a phylogeny of the study species from the Open Tree of Life and tested for phylogenetic signal in threat status, which proved significant (Fritz and Purvis *D* = 0.62; departure from a random distribution *p* < 0.001). We then repeated the full 127-model selection using phylogenetic logistic regression and refitted the focal models under both genus-random-effect and phylogenetic-random-effect mixed models. The best-supported model set, the sign of every trait effect, and the coefficient magnitudes are preserved across all frameworks, and two independent estimators find negligible residual phylogenetic correlation once floral variability is included. The association is therefore robust to phylogenetic non-independence rather than an artefact of it. These analyses appear in a new Methods subsection, a new Results subsection ("Robustness to phylogenetic non-independence"), a Discussion paragraph, and Supplementary Tables S2–S4.

*Suggested reference (Plos et al. 2026, Journal of Ecology).*
We are grateful for this suggestion. We now cite Plos et al. (2026) in the Introduction, where it supports our point that floral characters have often been overlooked in broad comparative and functional-trait studies despite their likely functional importance.

---

## Reviewer 1

**Overall — a more active voice, with clear identification of knowledge gained, interpretation, and recommendations.**
We have revised the Impact Statement, Results, and Discussion to state our findings, interpretations, and recommendations more directly, while retaining an impersonal register where it is conventional (Methods procedure and background). Specific changes are noted below.

### Impact Statement

*Identify the study system (why this location?) and connect to broader appeal.*
We have added text identifying the Caribbean as an orchid-diversity hotspot with high endemism and documented threat, described in a single comprehensive flora, and closing with the transferability of the framework to other clades and regions.

*Lines 12 and 15 — multiple sentences beginning with "This"; reword to be more specific and active.*
Reworded: "This study provides…" now reads "We provide…", and "This pattern is consistent…" now reads "Such uniformity is consistent…".

*Line 23 — take ownership of the framework.*
Reworded to "Our framework converts…".

### Abstract

*The abstract is methods/results-heavy; consider condensing the sign-direction and ROC AUC detail and adding interpretation, the number of threatened species evaluated, and more on why reduced variation matters.*
We have corrected the Abstract to reflect the final analysis (single floral-trait models, with petal-length CV best supported) and, in line with Reviewer 2's comment below, replaced the numeric performance statistics with a plain-language description of the model's discrimination and triage behaviour. The interpretation (species at higher risk show reduced floral variability) and the practical triage use are stated.

*The Spanish abstract broadens readership.*
We thank the reviewer and have retained it.

### Introduction

*Add the overall hypothesis and specific predictions, including any a priori expectations about which traits should matter.*
We have added a closing paragraph stating the hypothesis and directional predictions, including the a priori expectation that reproductive-precision structures (the column) should behave differently from display traits.

*Line 6 — specify what is responding.*
Clarified: the sentence now reads that intrinsic biological traits modulate "the taxonomic lineage's exposure, sensitivity, and capacity to respond" (and the adjacent "may depends" was corrected to "may depend").

*Line 27 — consider the classic paper on moth pigmentation by Kettlewell.*
Added: Kettlewell (1955) is now cited in the intraspecific-variation paragraph as a classic example of rapid trait–environment selection (industrial melanism), with the reference added to the bibliography.

### Materials and Methods

*Did the authors consider targeted interaction models?*
We agree this is worth checking and now report a small set of a priori interaction models among the leading perianth traits (petal-length CV × sepal-width CV, petal-length × labellum-length, and sepal-width × labellum-length), scored on the same class-weighted, multiply-imputed BIC scale as the main selection. None improves on the single-trait models: each raises BIC by roughly 8 units relative to the best single-trait model, and every interaction term is non-significant (all *P* > 0.5). We therefore retain the single-trait models as the most parsimonious description; this reinforces, rather than qualifies, the reported hierarchy.

*Line 57 — do not indent the first paragraph after a subheading.* Corrected per journal style.

*Line 59 — include units (mm).* Units added.

*Line 62 — was the normality assumption confirmed?* We now state the distributional checks performed; the coefficient of variation is scale-free and the range-based estimator assumes approximate normality within species, which we note explicitly.

*Line 65 — report the number of genera/clades and geographic scope (endemic/threatened proportions).* We now report the number of genera, the proportion of single-island endemics, and the threatened proportion.

*Line 67 — report the number of species excluded.* The number of excluded (Data Deficient/Not Evaluated) species is now reported (see also Reviewer 2 below).

*Line 71 onward — italicise* n *and other statistical abbreviations.* Corrected throughout.

*Line 77 — state why and what kind of missingness (e.g. MAR); cite Dumelle et al. 2025.*
We now describe the missingness mechanism explicitly: it arises chiefly from source reporting and is higher among Threatened species for several traits, a form of outcome-related missingness. We cite Dumelle et al. (2025) and Rubin (1987), and we show the results are robust to it (new Supplementary Tables S6–S7, Figure S5).

*Line 78 — cite the imputation package/method.* The mice package and predictive mean matching are now cited.

*Line 81 — define BIC before abbreviating; cite Schwarz (1978); likewise AICc.* Definitions and citations added, with a note on BIC's conservatism relative to AICc at small sample sizes.

*Line 87 — pooled via Rubin's rules? Please cite.* Confirmed and cited (Rubin 1987; Barnard and Rubin 1999).

*Line 98 — stray sentences.* We have moved them. The Rubin's-rules pooling sentences now follow the model-selection paragraph, grouping the regression fitting with its pooling, ahead of the effect-size (Cliff's δ) description.

*Line 103 — add a space (n = 240).* Corrected.

*Line 108 — spell out PR AUC and note the ROC vs PR distinction.* Expanded to Precision–Recall Area Under the Curve, with a clause on why PR AUC is preferred under class imbalance.

*Line 135 — the cross-validation slash sits oddly high.* Corrected.

*Line 144 — state the R version and update the year.* Updated to R version 4.6.1 (R Core Team 2026).

*Line 144 — set "mice" to distinguish the package name.* Package names are now styled consistently.

*Line 148 — where are the data available?* A Data Availability Statement now provides the DOI of an open repository in which all code and data are archived (Zenodo, https://doi.org/10.5281/zenodo.21418755; see Reviewer 2 below).

### Results

*Line 166 — "p = 0.056" → "P-value = 0.056".* Formatting standardised.

*Line 180 — use italics consistently.* Corrected.

*Line 184 — consider a post-hoc model with the top traits to confirm the hierarchy.* We have added the suggested post-hoc model. A petal-length CV × sepal-width CV interaction does not improve on the single-trait result: it increases BIC by 8.1 units relative to the best single-trait model, and the product term is non-significant (OR = 1.16, 95% CI 0.46–2.88, *P* = 0.76). The two other pairwise interactions among the leading traits behave identically (ΔBIC 7.8–8.4; all interaction *P* > 0.5). The single-trait petal-length model therefore remains the most parsimonious, confirming the hierarchy.

*Line 240 — if the permutation p is marginal, increase to 10,000 permutations.* Done. We re-ran the permutation test at B = 10,000 permutations. The result is materially unchanged: the permutation P-value is 0.053 (previously 0.058 at 1,000 permutations), with the null distribution centred on chance (mean null AUC = 0.500) and the observed mean ROC AUC = 0.578. The Methods, Results, Discussion, and Figure S3 caption now report B = 10,000 and P = 0.053. Discrimination remains weak but consistent and just outside conventional significance, exactly as described in the text.

### Discussion

*The Discussion is too passive; add clear acknowledgement of your interpretations and how the study advances knowledge.*
We have revised the Discussion to state our interpretations directly at the key points below.

*Line 264 — own the observed pattern.* The opening now reads "We find that orchids with greater within-species variability…".

*Line 267 — "suggests" used twice; use stronger phrasing with mechanism.* Revised to "indicates a parsimonious relationship" and "We interpret this to mean that…", with the mechanism made explicit.

*Line 272 — this paragraph is succinct; add conceptual depth.* Expanded and made interpretive. The paragraph now states the mechanism explicitly: within-population floral variability acts as a form of reproductive insurance, allowing a population to sample a broader region of pollinator preference space (a variance-buffering or portfolio effect). We further note that in the many deceptively pollinated orchids, where pollinators learn quickly to avoid unrewarding phenotypes, greater floral variability impedes this avoidance learning and sustains visitation, so that morphologically uniform populations are more readily learned and avoided.

*Line 280 — this is your interpretation; reword to own it.* Revised to "We interpret these results as evidence that…".

*Line 285 — add the taxonomic authority.* Added: the first mention now reads *Lepanthes rupestris* Stimson.

*Line 308 — abbreviate to L. rupestris.* Abbreviated at the second mention (the first mention retains the full binomial).

*Line 337 — avoid the em dash.* All em dashes have been removed and reworded (en dashes in numeric ranges are retained).

*Line 370 — consider expanding toward morphometric analyses; see Kriebel on Salvia.* We have added a future-directions sentence. It notes that the present approach is deliberately simple (univariate coefficients of variation of linear measurements) and does not capture three-dimensional shape, curvature, or symmetry; that these could be incorporated through geometric morphometrics (Kriebel et al. 2020); and that the simplicity of the CV-based measures is nonetheless an asset for triage at the scale of an entire flora.

---

## Reviewer 2

*Abstract — it is not necessary to quote test statistics; a verbal description is preferable.*
We agree and have removed the test statistics (ROC/PR AUC values, p-values, and threshold percentages) from the Abstract, replacing them with a plain-language description of the model's discrimination and its behaviour under a precautionary triage threshold. The corresponding numeric values remain in the Results.

*The rationale should be grounded more firmly in conservation decision-making, or reframed as a contribution to understanding the ecology of decline.*
We have added a paragraph to the Introduction that grounds the rationale in conservation decision-making. It describes the practical prioritisation context (a large fraction of Caribbean orchids lack a formal IUCN assessment, and assessment itself is constrained by expert time, funding, and access, so that decisions about which species to evaluate first are shaped by cost, feasibility, and institutional opportunity as well as biology), and positions the trait-based screen as one input among many rather than a determination of threat status. We state explicitly that the screen does not incorporate the economic, logistical, and political considerations that ultimately govern conservation action and is intended to complement, not replace, formal assessment. We have correspondingly tempered the "tool" language elsewhere.

*Line 65 — what is the advantage of collapsing IUCN categories to a binary response?*
The finer risk categories are too unevenly and sparsely populated at this sample size to support a reliable ordinal or multinomial model. Among the assessed Caribbean orchids, the Threatened species are heavily concentrated in the Endangered category (approximately 53 species), with Vulnerable represented by only five and the remaining categories (Critically Endangered, Near Threatened, Extinct in the Wild, and Extinct) fewer still; several classes therefore contain too few species for a stable multi-class fit. This is why we adopted the binary Threatened versus Not Threatened outcome, which also directly matches the screening/triage objective of flagging species for assessment. We note in the Methods that finer, ordinal resolution would require the larger cross-regional and cross-taxon datasets we identify as a priority for future work.

*Line 67 — discuss the implications of excluding Data Deficient/Not Evaluated species.*
We now report the proportion of DD/NE species and add a caveat that, because DD/NE species are often disproportionately threatened, their exclusion may bias risk estimates conservatively.

*The modelling does not account for phylogenetic non-independence.*
Addressed as described in our response to the Handling Editor. We add that threat status is indeed phylogenetically clustered (*D* = 0.62), but modelling that structure leaves the trait coefficients essentially unchanged, so the association is not generated by clade membership.

*There are no covariates; the association could be incidental to covariation with other traits or geographic factors.*
We have added a geographic covariate. From the distribution statements in Ackerman (2014) we classified each species as a single-island endemic or as occurring on two or more islands. Single-island endemism is, as the reviewer anticipated, a strong predictor of risk (odds ratio 23 to 33). Crucially, the perianth-CV effects are not confounded by it: once island endemism is included, they are preserved and strengthen, with petal-length (OR = 0.33, *p* = 0.017), sepal-width (OR = 0.39, *p* = 0.042), and labellum-length CV (OR = 0.44, *p* = 0.021) all becoming significant, while column-length CV remains null (new Methods and Results text, Supplementary Table S8). The island-adjusted predicted probabilities are shown for all seven traits in new Supplementary Figure S6. The floral signal therefore predicts risk independently of geographic range. Other species-level covariates (island area, deforestation) were not obtainable for this flora, which we note as a residual limitation.

*Line 76 — 57–73% missingness is very high; can multiple imputation be trusted?*
We note first that the stated figure was in error: the true per-trait missingness is 13–54% (median ~34%), consistent with the Table 1 sample sizes, and this is now corrected. We then show the imputations are plausible (observed and imputed distributions overlap; Figure S5) and that the trait–risk direction is preserved across the primary imputation, a re-imputation including the outcome, and a complete-case analysis (all odds ratios < 1; Supplementary Tables S6–S7), with the outcome-included estimates as strong or stronger. The associations are therefore not an artefact of imputation.

*Line 130 — why include a threshold that treats false negatives and positives as equally costly?*
We now present the equal-cost threshold only as a neutral reference alongside the cost-sensitive (5:1) threshold, which is the operationally recommended rule.

*Line 148 — make the code and data freely available.*
All data and code have been deposited in an open repository (Zenodo, https://doi.org/10.5281/zenodo.21418755), and the Data Availability Statement now provides this DOI.

*Lines 160–161 — the floral traits are likely collinear; please provide a correlation matrix and VIFs.*
We now report both. Because the CVs are strongly right-skewed and non-normal, we use Spearman rank correlations (consistent with the Spearman coefficient already reported for the labellum pair). Collinearity is moderate: all pairwise |*r*s| ≤ 0.81, and all variance inflation factors are below 5. Accordingly we retain the predictors but temper the interpretation, presenting the signal as broadly distributed across correlated perianth traits rather than attributing independent effects to single traits. The full matrix and VIFs are in Supplementary Table S5 and Figure S4.

*Lines 276–277 — is there evidence that pollination rates limit recruitment?*
We have grounded this claim. Orchids are, as a family, primarily pollination-limited, with characteristically low fruit set that depends on pollinator service and reproductive success that is highly skewed among individuals and years (Tremblay et al. 2005, now cited). We also note that the translation of reproductive success into recruitment is itself haphazard and stochastic in orchids, supported by demographic work documenting rarely-observed transitions, transient population dynamics, and persistent habitat instability (Tremblay et al. 2021; Ospina-Calderón et al. 2023; Ackerman et al. 2025). We therefore frame the link between floral variability and population persistence as probabilistic rather than deterministic, rather than asserting a direct pollination-to-recruitment effect.

---

*We thank the editor and reviewers again; we believe the revision is substantially strengthened.*
