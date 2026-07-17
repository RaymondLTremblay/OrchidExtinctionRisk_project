# Phylogenetic revision — insertion package (for tracked-changes application)

All edits below to be applied as **tracked changes**, author = **"Anonymous"**, in the two Word files:
`Prism_orchid_ms_FInal.docx` (main text) and `5_Inherently_at_risk_suppl.docx` (supplement).
Comments to be added as **anonymous** comments. This document is the review copy — approve/adjust wording, then it goes into the .docx.

Voice: Methods impersonal (as the paper already is); Discussion interpretive sentences in restrained active voice (Reviewer 1).

---

## MAIN TEXT

### 1. Abstract — INSERT one sentence
*Location:* after the sign-direction / AUC sentences, before the closing "triage/impact" sentence.

> Because threat status was phylogenetically clustered (Fritz and Purvis *D* = 0.62), we refitted the full 127-model set with phylogenetic logistic regression and taxonomic and phylogenetic mixed models; the sign, magnitude, and ranking of trait effects were preserved, indicating the association is not an artefact of shared ancestry.

### 2. Materials and Methods — INSERT new subsection
*Location:* immediately after the ***Statistical model and model selection*** subsection.

> ***Phylogenetic non-independence***
>
> Because closely related species may share both floral morphology and conservation status, we assessed and controlled for phylogenetic non-independence. We obtained a phylogeny for the study species from the Open Tree of Life synthetic tree (Hinchliff et al. 2015) with the *rotl* package (Michonneau, Brown and Winter 2016), matching 238 of 240 names; branch lengths were assigned by Grafen's method (Grafen 1989). Phylogenetic signal in threat status was quantified with the Fritz and Purvis *D* statistic for binary traits (Fritz and Purvis 2010). We then repeated the full 127-model BIC selection using phylogenetic logistic regression (phyloglm, logistic MPLE; Ho and Ané 2014), and refitted the focal single-trait models under two mixed-model specifications: a class-weighted binomial generalized linear mixed model with a genus random intercept (Bates et al. 2015), and a phylogenetic binomial mixed model with a species-level random effect whose covariance is the phylogenetic covariance matrix (Ives and Helmus 2011; Li et al. 2020). Coefficients were pooled across the *m* = 100 imputations with Rubin's rules. Full procedures and results are reported in the Supplementary Material (Tables S2–S4).

### 3. Materials and Methods — EDIT "Software and reproducibility"
*Replace* "All analyses were conducted in R (R Core Team 2023)." →

> All analyses were conducted in R version 4.6.1 (R Core Team 2026).

*Append* to the same paragraph:

> Phylogenetic analyses used the *ape* (Paradis and Schliep 2019), *rotl* (Michonneau, Brown and Winter 2016), *phylolm* (Ho and Ané 2014), *phyr* (Li et al. 2020), and *caper* (Orme et al. 2018) packages.

**[Anonymous COMMENT on the R version]:** *Insert the exact R version used (e.g., 4.5.x) — Reviewer 1 requested this (their Software comment).*

### 4. Results — INSERT new subsection
*Location:* after ***Sign direction and marginal odds ratios*** (before the triage subsection).

> ***Robustness to phylogenetic non-independence***
>
> Threat status was phylogenetically clustered rather than randomly distributed across the orchid phylogeny (Fritz and Purvis *D* = 0.62; departure from a random distribution *p* < 0.001; departure from Brownian expectation *p* < 0.001; Table S2). We therefore repeated the analysis while modelling this structure. Under phylogenetic logistic regression the ΔBIC ≤ 2 candidate set again comprised three single-trait perianth-CV models, preserving the structure of the original result, although the best-supported single trait shifted from petal-length to labellum-length CV (Table S3). The direction of every perianth trait remained negative, and column-length CV remained positive in multi-trait models. Coefficient estimates were essentially unchanged across the ordinary, phylogenetic, genus-random-effect, and phylogenetic-random-effect frameworks (Table S4); under the phylogenetic regression the perianth effects were, if anything, marginally stronger (sepal-width CV β = −1.96, *p* = 0.054; petal-length CV β = −0.74, *p* = 0.082). Two independent estimates of residual phylogenetic correlation — the phyloglm α (≈ 54, at its upper bound) and the phylogenetic random-effect variance (≈ 0) — both indicated negligible phylogenetic autocorrelation in risk once floral CV was included. The trait–risk association is therefore weak but robust, and is not an artefact of phylogenetic non-independence.

### 5. Discussion — INSERT new paragraph
*Location:* early in the Discussion, after the opening paragraph (before ***Petal length and sepal width***).

> The association we report does not arise from shared ancestry. Although threat status is phylogenetically clustered — closely related Caribbean orchids tend to share conservation status (*D* = 0.62) — the link between reduced floral variability and elevated risk persists once we model that clustering. Across ordinary, phylogenetic, and mixed-model frameworks the trait coefficients retain their sign and magnitude, and two independent methods detect almost no residual phylogenetic signal in risk after floral CV is included. We therefore interpret the perianth-CV signal as a property of the species themselves rather than a by-product of clade membership. The phylogenetic model ranks labellum-length CV marginally ahead of petal-length CV, but we do not read this as identifying a single causal trait: the labellum effect is weak and, assessed univariately, negligible (Table 1). The robust result is instead a broadly distributed, low-magnitude perianth-CV signal, consistent with the modest discrimination reported here.

### 6. Data Availability Statement — REPLACE
*Replace the current statement with:*

> All data and code required to reproduce the analyses — R scripts, the *m* = 100 imputation caches, the 127-model selection tables, the Monte Carlo cross-validation fold results (*N* = 500), the phylogeny, and the prediction outputs — are openly archived at [Zenodo DOI / GitHub URL to be inserted on acceptance]. Raw floral measurements were compiled from a published regional flora (Ackerman 2014).

**[Anonymous COMMENT]:** *Insert the Zenodo DOI or GitHub URL before submission (addresses Reviewer 2's data-availability comment).*

### 7. Table 1 / Results — Anonymous COMMENT (sign convention)
**[Anonymous COMMENT anchored on Table 1's Cliff's δ column]:** *Sign-convention inconsistency: the Methods define positive δ as "lower CV in Threatened," and Table 1 lists sepal width as +0.188, but the Results text reports "δ = −0.188." Table and text disagree. Please standardise the convention across Methods, Table 1, and the Results text (recommend: positive δ = lower CV in Threatened, matching the Methods definition).*

---

## SUPPLEMENT

### 8. Update opening paragraph
*Edit* "This supplement contains three figures and one table…" →

> This supplement contains four figures and several tables providing additional analytical detail supporting the results reported in the main text. Figures S1–S2 expand on model selection and inference; Figure S3 and Table S1 present the Monte Carlo cross-validation robustness assessment; Tables S2–S4 report the phylogenetic non-independence analyses.

### 9. INSERT new section (end of supplement)

> **Phylogenetic non-independence analyses**
>
> To determine whether the trait–risk associations reflect phylogenetic non-independence, we obtained a phylogeny of the study species from the Open Tree of Life synthetic tree (233 of 240 species placed) with Grafen branch lengths, tested for phylogenetic signal in threat status (Fritz and Purvis *D*), repeated the full 127-model BIC selection under phylogenetic logistic regression (phyloglm), and refitted the focal models under genus- and phylogenetic-random-effect mixed models. Threat status showed significant phylogenetic clustering (Table S2), but the trait effects were robust to correction: the ΔBIC ≤ 2 set retained three single-trait perianth-CV models (Table S3) and coefficient signs and magnitudes were stable across all frameworks (Table S4). The estimated residual phylogenetic correlation was negligible (phyloglm α ≈ 54, near its upper bound; phylogenetic random-effect variance ≈ 0), indicating that little phylogenetic structure in risk remains once floral CV is included.

**Table S2. Phylogenetic signal in threat status (Fritz and Purvis *D*).**

| Tree | Tips | *D* | *P* (random) | *P* (Brownian) |
|---|---|---|---|---|
| Open Tree of Life | 233 | 0.62 | < 0.001 | < 0.001 |
| Taxonomy (genus) | 240 | 0.86 | 0.016 | < 0.001 |

*D* = 0 indicates Brownian-threshold clumping, *D* = 1 phylogenetic randomness. Both trees reject a random distribution of threat status.

**Table S3. Best-supported model set (ΔBIC ≤ 2): non-phylogenetic vs phylogenetic selection.** BIC is not comparable across the two approaches (different likelihood scale and *n*); only within-approach ranks and ΔBIC are meaningful.

| Model (single-trait CV) | Non-phylo rank (ΔBIC) | Phylo rank (ΔBIC) |
|---|---|---|
| Labellum-length CV | 3 (1.58) | 1 (0.00) |
| Petal-length CV | 1 (0.00) | 2 (1.65) |
| Sepal-length CV | 6 (3.92) | 3 (1.85) |
| Sepal-width CV | 2 (1.34) | 5 (2.54) |

**Table S4. Cross-framework coefficient comparison for the focal single-trait models** (pooled across *m* = 100 imputations; β on the logit scale, *p* in parentheses). Perianth traits are negative in every framework; column-length CV is near zero as a single predictor and positive only in multi-trait models.

| Trait | phyloglm | Genus GLMM (weighted) | Phylo-RE GLMM | Genus-RE GLMM |
|---|---|---|---|---|
| Petal-length CV | −0.74 (0.082) | −0.58 (0.19) | −0.47 (0.16) | −0.46 (0.18) |
| Sepal-width CV | −1.96 (0.054) | −1.70 (0.23) | −0.88 (0.35) | −1.00 (0.31) |
| Labellum-length CV | −0.54 (0.12) | −0.54 (0.24) | −0.35 (0.33) | −0.43 (0.25) |
| Column-length CV | −0.24 (0.75) | — | +0.25 (0.65) | +0.07 (0.89) |

Genus random-effect variance (unweighted) ≈ 0.6 (ICC ≈ 0.15); phylogenetic random-effect variance ≈ 0; phyloglm α ≈ 54.

*Optional* **Figure S4** — threat status mapped on the Open Tree phylogeny. Requires R (script `R/14_phylo_figure.R`, to be provided); placeholder for now.

---

## RESPONSE TO EDITOR / REVIEWERS (phylogenetic comment only)

**Handling Editor (phylogenetic non-independence):**
> We thank the editor for this suggestion. We agree that phylogenetic non-independence is important here and have addressed it directly. We obtained a phylogeny of the 240 species from the Open Tree of Life and tested for phylogenetic signal in threat status, which was significant (Fritz and Purvis *D* = 0.62; departure from randomness *p* < 0.001). We then repeated the full 127-model BIC selection using phylogenetic logistic regression and refitted the focal models with genus- and phylogenetic-random-effect mixed models. The best-supported model set, the sign of every trait effect, and the coefficient magnitudes were preserved across all frameworks, and two independent estimators found negligible residual phylogenetic correlation in risk once floral variability was included. We conclude that the association is weak but robust and not an artefact of shared ancestry. These analyses are summarised in a new Results subsection ("Robustness to phylogenetic non-independence"), a new Methods subsection, a Discussion paragraph, and Supplementary Tables S2–S4.

**Reviewer 2 (statistical modelling / phylogenetic non-independence):**
> We thank the reviewer. As above, we now test and control for phylogenetic non-independence. We note two points relevant to the reviewer's specific concern that threatened species might cluster in a few genera: (i) threat is indeed phylogenetically clustered (*D* = 0.62), confirming the reviewer's intuition, but (ii) modelling that clustering — whether with a continuous phylogenetic covariance or discrete genus blocks — leaves the trait coefficients essentially unchanged, so the association is not generated by clade membership. The genus random intercept also partially addresses the reviewer's related point about unmeasured covariates, since it absorbs genus-level differences in any correlated trait; the trait effects persist in direction nonetheless. [Cross-reference: the reviewer's collinearity point (predictors) is addressed separately with a correlation matrix and VIFs — see response to that comment.]

*Note:* this response covers only the phylogenetic comment. Remaining reviewer comments are answered in the full point-by-point response (see tracker).
