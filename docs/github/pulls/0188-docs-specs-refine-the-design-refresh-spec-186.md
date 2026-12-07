# Pull request #188: docs(specs): refine the Design refresh spec (#186)

- **State:** merged
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Merged:** 2026-11-18
- **Branch:** `docs/design-refresh-spec-refine`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/188

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Local copy of the refined Spec #186 and its Interview Ledger (L10–L21), after the refinement review.

- Saving the group screen needs a connection; Save is disabled while saving.
- Linked adults get a "Your {group}" header with Add people and Edit answers.
- "Same answers as" copies visible answers only; a new group needs one person and starts with no linked adults; save order is group → group answers → people.
- Cover photo: `cover: {path, updatedAt}`, Drift v18, own Storage rules test for all twelve roles, file deleted on removal and event deletion, CORS per project.
- Gallery goldens run in CI under a `design` tag.
- 600–839 px keeps the phone layout; list and detail rules defined, Budget is expense → expense.
- Guard test has an exact list; durations, icons and the PDF theme become tokens.
- Icon set chosen at Round 1 mockups; banner icon falls back template → eventType → plain.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
