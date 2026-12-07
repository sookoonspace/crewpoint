# Pull request #157: feat(app): export counts and the roster, and freeze counts for suppliers

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/export-freeze-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/157

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

App half of #84 (Stage 1.7: Count export and freeze). Server half: #156.

- **Export** (counts screen, `reports.export`): a sheet with *Include private fields* (off by default) and three CSVs: **Counts** built in the app (`countsCsv`: whole event then each session in time order, by category and each choice field option plus "No answer"), **Roster** through `exportRoster` (disabled with private fields on unless `participants.readPrivate`), and **Changes since the freeze** (`changesCsv`). Cells are neutralised. Export failures offer Try again.
- **Freeze** (`reports.export`): a dialog with an optional note, then `freezeCounts`. The screen shows "Frozen <date> · <note>" and lists every count that changed since ("Lunch · Total: 24 → 26 (+2)"), or "No changes"; with several freezes, a picker compares with an earlier one. Failures explain, and can be tried again.
- Words in exported CSVs come from `context.strings` (`CountLabels`).
- Fixed in passing: the freeze dialog owns its text controller, so closing it never touches a disposed one.

Scenarios B-10, B-14 and GE-04 (count, filter and export by a custom field) are finished and on the CI list.

Tests: export and changes logic, 11 counts journeys (5 new), acceptance in Dart and on the server.

Closes #84

🤖 Generated with [Claude Code](https://claude.com/claude-code)
