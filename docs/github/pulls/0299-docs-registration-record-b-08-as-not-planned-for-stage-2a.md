# Pull request #299: docs(registration): record B-08 as not planned for Stage 2A

- **State:** merged
- **Opened:** 2026-11-29 by sookoonspace
- **Closed:** 2026-11-29
- **Merged:** 2026-11-29
- **Branch:** `docs/b08-not-planned`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/299

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #250.

- B-08, "Directory opt-in setting per family (default off)", was listed on #250's acceptance criteria but isn't part of duplicates, and CrewPoint has no family directory yet. By the owner's decision it is not planned for Stage 2A, so `scenarios.json` now records it as NOT BUILT with that reason.
- `docs/testing/CONVENTION_TEST_REPORT_v4.md` is regenerated: only B-08's line and the totals change (not built 52 → 53, platform 88 → 87).
- The local copy of #250 in `ai_specs/stage-2a-registration-work-items.md` has its criteria ticked, with the B-08 note.

No code changes.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
