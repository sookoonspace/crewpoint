# Pull request #155: feat(app): show headcounts per event and session at counts

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/counts-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/155

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

App half of #83 (Stage 1.7: Counts). Server half: #154.

- **`counts` route (`CountsScreen`)**, hub entry for `counts.read`: the whole event (people and groups, by category, by each choice or yes/no field with field labels and "No answer"), then each session with its total, expanding to category and field counts. Shows "Last updated …" and **Recalculate now** (`MemberCalls.recalculateCounts`).
- States: loading; not counted yet (with Count now); load error with retry; recalculating offline says it needs a connection and keeps the last counts (Firestore's cache keeps them offline); other failures offer another try. Without `counts.read` there is nothing to see.
- `EventStats` reads `stats/current`; `eventStatsProvider` is watched only for `counts.read`.
- Settings capacity line uses the counts total when there is one ("26 of 400 attending").

Scenarios B-04 and B-05 (server acceptance in #154) are finished and on the CI list. GE-04 also needs export, which comes with #84.

Tests: stats model, 6 counts journeys, settings capacity, hub, layout at 200% text.

Closes #83

🤖 Generated with [Claude Code](https://claude.com/claude-code)
