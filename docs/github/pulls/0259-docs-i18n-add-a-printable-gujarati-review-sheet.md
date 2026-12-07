# Pull request #259: docs(i18n): add a printable Gujarati review sheet

- **State:** merged
- **Opened:** 2026-11-22 by sookoonspace
- **Closed:** 2026-11-22
- **Merged:** 2026-11-22
- **Branch:** `docs/gujarati-review-pdf`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/259

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
- Adds `docs/i18n/gujarati-review.pdf`, a printable sheet for a second native-speaker review (Spec #233 Req 59b). It contains the 63 key words with known wrong spellings, every translated screen string, and the test email, each with an **OK** box and a **Correction / note** column.
- Adds `scripts/gujarati_review_pdf.py`, which rebuilds the sheet from `gujarati_terms.json`, the ARB files and the email templates. It renders through headless Chrome with the app's Noto Sans Gujarati font, so conjuncts display correctly.
- `docs/i18n/gujarati-terms.md` points to the sheet and says how to rebuild it.

No app or functions code changes.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
