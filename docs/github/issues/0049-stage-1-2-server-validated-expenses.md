# Issue #49: Stage 1.2: Server-validated expenses

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-03
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/49

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Move expense create and edit to a callable that validates money, and make the expense form handle having no connection.

## Required context
- Approved with the Work Item proposal (2026-11-03): permissions that do not exist until #66 are treated as owner or admin until that cutover, then #66 moves the check to the named permission.
- Approved with the Work Item proposal (2026-11-03): migration maps creator to Owner, admins to Admin, and everyone else to Participant. Adding your own expense and creating tasks stay open to every member except Observer and Vendor, because no catalogue permission covers them and Req 34 preserves access.
- Follows Spec section 1.2: keeps working for current members, and a regression test is written first.
- `lib/app/features/budget/data/expense_repository.dart`, `lib/app/features/budget/domain/models/expense.dart`, the expenses block in `firestore.rules`, and the budget robot `test/robots/budget_ledger_robot.dart`.
- Payment expense creation stays open until #50 closes it, so settle-up keeps working between the two items.

## Acceptance criteria
- [x] Expense create and edit go through a callable, listed in `functions/src/index.ts` and `docs/cloud-functions-guide.md`.
- [x] It rejects non-positive or non-finite amounts, amounts over a configured maximum, splits whose total differs from the amount by more than 0.01 per split, and payers or split users who are not members.
- [x] It writes `involvedUids` on every expense it saves.
- [x] Who may act keeps today's rule: a member adds an expense as its payer, and the payer, owner or admin may edit it.
- [x] Rules deny direct client expense create and update, apart from the payment path noted above.
- [x] Existing stored records stay readable, including negative payment splits.
- [x] Without a connection, the expense form keeps what was entered, explains that it needs a connection, and offers retry.
- [x] Forged amounts and splits are rejected in emulator tests.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenario FND-01 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 26
- Requirements: 6, 6a
- Technical Decisions: 4a, 5, 7
- Scenarios: FND-01
- Interview Ledger: L17

## Blocked by
- #48 Stage 1.1: Backend tests in CI and general acceptance suite
