# Pull request #132: feat(app): read names from event profiles and gate task budgets

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/money-privacy-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/132

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #71 (app side; the server side was #131).

## What changes
- **Names and handles (Req 37):**
  - `usersByIdProvider` is now keyed by the event ID. It returns everyone with a profile in `events/{id}/profiles`, including people who left, whose names now show on old messages and tasks.
  - Your own name falls back to `users/{uid}` until the server copies it.
  - Every caller was updated.
- **Pay links:** the settle-up controller and the event budget page read handles from the event's profiles, never from `users/{uid}`. A test checks the Venmo link uses the profile handle and not one left in `users/{uid}`.
- **Task budget figures (Req 36):**
  - `taskBudgetsProvider` streams `taskBudgets` only for `budget.read` holders. For everyone else it is empty, with no query the rules would refuse.
  - The task list and detail screens merge it in.
  - The figure is never written to the task or to Drift.
  - Creating or editing a task saves a changed figure in the same batch.
- **Forms and filter:**
  - The budget field shows only with `budget.edit`.
  - A copied figure is dropped when duplicating without that permission. Editing without it keeps the existing figure.
  - The "Has budget" filter shows only with `budget.read`.
- **UI role matrix:** every preset is checked for whether it sees the task's budget figure and the "Has budget" filter.
- `userRepositoryProvider` now uses `firestoreProvider`, so tests that override Firestore get the fake.

## Not deployed
The #71 rules and functions go to dev with this, after asking. Before that, the migration must run again on dev to fill `profiles` and move existing figures.

## Tests
- `flutter analyze` and `dart run custom_lint` are clean.
- `flutter test`: 1,188 passed.
- `test_acceptance/` shows the same 6 planned gaps as `main`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
