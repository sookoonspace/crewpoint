# Issue #87: Stage 1.8: Expense and task mirrors apply only changes

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-11
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/87

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Stop expense and task mirrors rewriting rows in a way that triggers a UI update per row.

## Required context
- `lib/app/features/budget/data/expense_repository.dart`, `lib/app/features/tasks/data/task_repository.dart`, and the DAOs in `lib/app/core/database/daos/`.
- Coordinate with #72 if it is in progress, since it also changes the expense query.

## Acceptance criteria
- [x] Expense and task mirrors apply only changes.
- [x] They do not write once per row in a way that triggers a UI update per row.
- [x] A test proves that one changed document causes one bounded UI update.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 25
- Requirements: 59

## Blocked by
None - ready to start
