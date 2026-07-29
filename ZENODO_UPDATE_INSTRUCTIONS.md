# Zenodo update — EXT-2026-0015 (2026-07-23)

**Concept DOI (unchanged, cited in the paper):** `10.5281/zenodo.21418755`

## Situation
The deposit is already **published**. None of the analysis files changed since it was built
(all `R/` scripts pre-date the archive), so the code/data are already current. What was out of
date was the **metadata/description** and a **DOI placeholder** left inside the archived
`README.md` and `CITATION.cff` (they still said `10.5281/zenodo.XXXXXXX`).

Prepared for you:

- `OrchidExtinctionRisk_v1.0.1.zip` — the published archive with **only three files corrected**
  (`README.md`, `CITATION.cff`, `.zenodo.json`): real concept DOI inserted, version bumped to
  1.0.1, and the description rewritten to spell out every analysis and *why* it was added.
- `README.md`, `CITATION.cff`, `.zenodo.json` — the same corrected files for the **GitHub repo**
  (already written to the project root; push them).
- `Zenodo_description_paste.txt` — the new description as plain text, ready to paste.

## What to do on Zenodo — pick one

**Option A — description only (no new DOI).** On the record click **Edit**, replace the
*Description* with the new text (`.zenodo.json` / `Zenodo_description_paste.txt`), **Save**.
Fast; updates the landing page; no new version, no DOI change.

**Option B — new version (recommended, also fixes the DOI inside the archived files).**
On the record click **New version** → upload `OrchidExtinctionRisk_v1.0.1.zip` (replacing the
old ZIP) → set **Version = 1.0.1** → paste the new description → **Publish**. This mints a new
*version* DOI under the same *concept* DOI. Because the manuscript cites the **concept** DOI
(`10.5281/zenodo.21418755`, which always resolves to the latest version), **no change to the
paper is needed.**

## Still for later (at acceptance, not now)
- Add the **article DOI** to the Zenodo record under *Related works* → "is supplement to".
- **Rotate the GitHub PAT** embedded in `.git/config`.
