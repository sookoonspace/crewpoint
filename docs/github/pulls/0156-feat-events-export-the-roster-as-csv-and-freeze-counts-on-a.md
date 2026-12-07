# Pull request #156: feat(events): export the roster as CSV and freeze counts on a date

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/export-freeze-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/156

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Server half of #84 (Stage 1.7: Count export and freeze).

- **`exportRoster`** (callable): active people as CSV (name, group, category, arrival and departure in the event's zone, standard answers). Private answers and birth dates only with `includePrivate`, which needs `participants.readPrivate` (Req 53). Needs `reports.export` and `participants.read`.
- **`freezeCounts`** (callable): counts now and keeps the numbers in `countFreezes/{id}` with `frozenAt`, `frozenBy` and an optional label (Req 54). Freezing again adds another; earlier ones stay. Needs `reports.export`.
- Both decisions are the owner's (2026-11-11): `reports.export` for export and freeze; freeze now and keep history.
- `toCsv` / `neutraliseCell` in `imports/csv.ts`: quoted, formula cells neutralised (matches the app's `neutraliseCsvCell`).
- Rules: `countFreezes` read with `counts.read`, written by nobody.

Acceptance: B-10 (26 rows, 18/2/6 by diet, F8 absent) and B-14 (a freeze keeps M2 at 24 after Jaya opts back in, live shows 25).

Tests: CSV writer 3, export/freeze 6, rules 1, acceptance 2. `npm run build` and `npm test` pass (1,112).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
