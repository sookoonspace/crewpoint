# Pull request #161: fix(app): apply only changed tasks and expenses in one transaction

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `fix/mirror-changes`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/161

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

#87 (Stage 1.8: Expense and task mirrors apply only changes), Req 59. App only.

- **Before:** each snapshot rewrote every task (or expense and its splits) row by row, so with 60 tasks one changed task caused **21 screen updates**, and one changed expense 4.
- **Now:** the first snapshot reconciles the whole event (upserts, and removes rows the query no longer returns); later snapshots apply only `docChanges` (added, modified, removed). Each snapshot is written in **one Drift transaction**, so one changed document is **one update**. A removed expense takes its splits with it. A metadata-only task snapshot still moves no rows.
- The `kIsWeb` forks are unchanged.

Tests (`test/app/features/budget/mirror_changes_test.dart`, written red first): for tasks and expenses, the first snapshot fills the mirror in at most two updates; one changed document gives exactly one update; a deletion gives one update and removes the row (and splits).

`flutter analyze`, `custom_lint` clean; `flutter test` 1,541 pass.

Closes #87

🤖 Generated with [Claude Code](https://claude.com/claude-code)
