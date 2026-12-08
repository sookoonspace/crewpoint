# Pull request #341: feat(pdf): prototype server PDFs with Gujarati shaping on dev

- **State:** merged
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-08
- **Merged:** 2026-12-08
- **Branch:** `feat/pdf-prototype`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/341

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #324 (Spec #321 Req 54, TD 7). The work item stays open until the owner checks the Gujarati sample on their phone.

## What
- `renderPdf(html)` (`functions/src/pdf/renderPdf.ts`): HTML in, PDF bytes out, with `puppeteer-core` 25.19.0 and `@sparticuz/chromium` 158.0.0. One browser per instance. Both packages are ES modules only and load through Node's own `require`.
- The fonts are bundled: Noto Sans Gujarati and Inter, copied from `assets/fonts/` into `functions/fonts/` by `npm run gen:fonts`, with a test that the copy matches. Templates embed them as data URLs (`pdfFontCss`, `PDF_FONT_STACK`).
- `renderPdfPrototype`: a private HTTPS function that answers 404 outside `crewpoint-dev` and `demo-` projects. It renders an English receipt, a Gujarati receipt and a report into Storage `pdfPrototype/` and returns timings and the container's peak memory. Clients can't reach `pdfPrototype/`; a rules test covers it.
- Tests (`functions/test/pdf/`): each sample renders to a PDF of at least one page; the Gujarati receipt embeds Noto Sans Gujarati; the prototype saves to the Storage emulator. They use the machine's Chrome (`/usr/bin/google-chrome` on CI) and are skipped, with a message, where there is none.
- Naming guardrail: CSS `font-family` is now exempt, as `fontFamily` already was, with a scanner test.
- Docs: `docs/ops/pdf-rendering.md`, the function registry, CLAUDE.md, the capabilities doc and the to-do list.

## Measured on dev (deployed with the owner's approval; stg and prod untouched)
| Memory | Run | Whole call | Peak memory |
| --- | --- | --- | --- |
| 2 GiB | cold | 10.4 s | 624 MiB |
| 2 GiB | warm | 2.1–2.5 s | 632 MiB |
| 1 GiB | cold | 7.9–8.7 s | 635 MiB |
| 1 GiB | warm | 2.1–2.3 s | 637 MiB |

The settings are 1 GiB, 1 CPU, a 60 s timeout, concurrency 1 and at most 1 instance. Starting Chromium takes 5–7 s of a cold call. Each warm document takes about 0.5 s. The Chromium on dev shapes ક્ષ, શ્ર and દેરોદ correctly in the downloaded PDFs. The owner's phone check is still pending.

## Checks
- `npm run build`; `npm test`: Test Suites 111 passed, Tests 1,879 passed
- `flutter test test_acceptance/naming_guardrail_test.dart` passes

🤖 Generated with [Claude Code](https://claude.com/claude-code)
