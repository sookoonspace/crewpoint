# Issue #57: Stage 1.2: Departed members and dispute window

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-04
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/57

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Let former members' debts be settled, warn people leaving with a balance, and time-limit disputes with an event setting.

## Required context
- Approved with the Work Item proposal (2026-11-03): permissions that do not exist until #66 are treated as owner or admin until that cutover, then #66 moves the check to the named permission.
- Follows Spec section 1.2: keeps working for current members, and a regression test is written first.
- `functions/src/events/disputeSettlement.ts`, `lib/app/features/budget/domain/models/balance_ledger.dart`, and `lib/app/features/budget/presentation/widgets/settle_sheet.dart`.
- Open Question 2: the 30-day default is a setting, and can change.

## Acceptance criteria
- [x] Debts stay visible, labelled by the existing "(no longer in event)" name.
- [x] Anyone with `money.record` can record a settlement on a departed person's behalf.
- [x] Leaving shows a warning if the person has an outstanding balance. Leaving is not blocked.
- [x] `settings.disputeWindowDays` (default 30) limits disputes, enforced in `disputeSettlement`.
- [x] The dispute option explains when the window has closed.
- [x] Time checks use `Clock` in the app and a clock seam in the backend.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenarios FND-09, FND-10 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 27
- Requirements: 15-16
- Scenarios: FND-09, FND-10

## Blocked by
- #48 Stage 1.1: Backend tests in CI and general acceptance suite
