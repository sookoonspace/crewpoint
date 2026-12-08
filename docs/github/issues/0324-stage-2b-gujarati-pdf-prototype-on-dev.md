# Issue #324: Stage 2B: Gujarati PDF prototype on dev

- **State:** closed
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-08
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/324

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
Prove the server-side PDF renderer before anything builds on it: a dedicated Cloud Function renders an HTML receipt and a one-page finance report to PDF with a headless browser and bundled Noto Sans Gujarati, measured on dev for memory, cold start and render time, and checked by the owner on their phone.

## Required context
- Spec #321 Requirement 54, Technical Decision 7; Interview Ledger L21, L45.
- Issue #29: the app's Dart PDF library does not shape Gujarati conjuncts; the app's PDF exports stay as they are until Stage 3.
- Functions run Node 22 (`functions/package.json`); pick a headless Chromium build that fits Cloud Functions v2 (for example `puppeteer-core` with a Lambda-style Chromium) and record the choice, memory setting and measurements in `docs/ops/pdf-rendering.md`.
- Fonts from `assets/fonts/gujarati/` (Noto Sans Gujarati); the sample text includes ક્ષ, શ્ર and દેરોદ, English beside Gujarati, and amounts.

## Acceptance criteria
- [x] A `renderPdf` module (pure HTML in, PDF bytes out) with a function that renders a sample English and a sample Gujarati receipt and a sample report, saving them to Storage under `pdfPrototype/` on dev.
- [x] The function's memory, timeout and region are set from measurements; cold-start and warm render times and peak memory are recorded in `docs/ops/pdf-rendering.md`.
- [x] Backend test renders the sample HTML under the emulators (or is skipped with a clear reason where the browser cannot run in CI) and checks the PDF has one or more pages and embeds the Gujarati font.
- [x] Deployed to dev only after the owner approves that deploy; the owner opens the Gujarati sample on their phone and confirms ક્ષ, શ્ર and દેરોદ render correctly; the result is ticked with the date in the to-do list.
- [x] If shaping or memory fails, the Work Item stops and reports the alternative before receipts (#332) or reports (#337) start. *(Not needed: shaping and memory passed on dev, Dec 8, 2026; PR #341.)*
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- Requirements: 54
- Technical Decisions: 7
- Testing Strategy: 3
- Interview Ledger: L21, L45

## Blocked by
None - ready to start

## Comments

### sookoonspace on 2026-12-08

Done in #341 (merged). renderPdfPrototype is on crewpoint-dev only (1 GiB, peak 637 MiB, about 8-10 s cold, 2 s warm; docs/ops/pdf-rendering.md). The owner checked the Gujarati receipt on their phone on Dec 8, 2026: ક્ષ, શ્ર and દેરોદ render correctly. Staging and live untouched. Receipts (#332) and reports (#337) can build on renderPdf.
