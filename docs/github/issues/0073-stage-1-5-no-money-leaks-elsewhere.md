# Issue #73: Stage 1.5: No money leaks elsewhere

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-08
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/73

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Make every other path that carries money follow expense access.

## Required context
- `functions/src/events/onExpenseCreated.ts`, `functions/src/events/onSettlementDisputed.ts`, `functions/src/notifications/templates.ts`, the settlement notice from #50, `lib/app/features/budget/data/expense_export_pipeline.dart`, and `lib/app/features/budget/data/expense_pdf_builder.dart`.

## Acceptance criteria
- [x] Expense pushes go only to people who may read that expense, and leave out the amount otherwise.
- [x] Settlement notices in chat leave out the amount unless the access option is Everyone.
- [x] The global Budget tab, reports and exports all follow the same access.
- [x] A test covers each of these paths.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenario H-05 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- Requirements: 38f
- Scenarios: H-05
- Interview Ledger: L15

## Blocked by
- #72 Stage 1.5: Expense access setting

## Comments

### sookoonspace on 2026-11-08

Done in #135 (server) and #136 (app).

- **Expense pushes:** they go only to people who may read the expense, amount included. Tests cover every access option.
- **Settlement notices:** the chat notice shows the amount only when everyone who can read chat can read every expense. That is Everyone, unless an Observer or Vendor has been given chat. Otherwise it reads "Settled up with a member".
- **Global Budget tab and PDF export:** for limited members, both use `getMyBalance`. The CSV lists only readable expenses.
- **H-05** is finished and on the CI list.
