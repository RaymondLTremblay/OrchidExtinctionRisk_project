# ScholarOne upload checklist — EXT-2026-0015 (revision)

Start from **Manuscripts with Decisions → Create a Revision** (not a new submission).
Designation labels vary by journal — pick the closest match in the dropdown.

## Files to upload (in this order → controls the merged review PDF)

| # | File | Designation | Notes |
|---|------|-------------|-------|
| 1 | Prism_orchid_ms_CLEAN.docx | Main Document | Clean accept-all MS = primary file |
| 2 | Prism_orchid_ms_TRACKED_phylo.docx | Marked-up / Tracked-Changes Manuscript | So reviewers see what changed |
| 3 | 5_Inherently_at_risk_suppl_TRACKED_phylo.docx | Supplementary Material | Tracked supplement (shows new analysis) |
| 4 | Figure_1_marginal_effects.png | Figure → Figure 1 | 300 dpi |
| 5 | Figure_2_mccv_performance.png | Figure → Figure 2 | 300 dpi |
| 6 | Graphical_Abstract.png | Graphical Abstract | |
| 7 | Accessibility_Descriptions_EXT-2026-0015.xlsx | Accessibility Descriptions (or Supplementary Material) | Do not rename |

Optional: 5_Inherently_at_risk_suppl_CLEAN.docx (Supplementary Material);
Cover_Letter_Revision_EXT-2026-0015.docx (if cover letter is a file field, not a text box).

DO NOT upload 1_Inherently_at_Risk_Title.docx (stale title page; clean MS carries the correct one).

## Other steps
- Response to Reviewers: paste contents of Response_to_Reviewers.docx into the "Response to Decision Letter / Author's Response" box (attach the .docx too if allowed).
- Cover letter: paste body of Cover_Letter_Revision_EXT-2026-0015.docx into the Cover Letter box (Details & Comments step) — this carries the word-count request to Roberts.
- Accessible Materials question: answer YES; confirm the accessibility .xlsx is attached.
- Word count field (if present): 6,995.
- Confirm carried-over Title, Abstract, Keywords, and author list.

## Before Submit
Open the merged PDF proof: confirm clean MS renders, both figures + graphical abstract appear, supplement attached, tracked-changes file present. Then Submit.

## After acceptance (later, not now)
- Add the article DOI to the Zenodo record (Related works → "is supplement to").
- Rotate the GitHub PAT in .git/config.
- Push the corrected README / CITATION.cff / .zenodo.json to GitHub.

## Zenodo (done 2026-07-23)
Concept DOI 10.5281/zenodo.21418755 (cited in paper) → now resolves to version 1.0.1 (10.5281/zenodo.21510985).
