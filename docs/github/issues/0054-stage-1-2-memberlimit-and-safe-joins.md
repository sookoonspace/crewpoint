# Issue #54: Stage 1.2: memberLimit and safe joins

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-04
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/54

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Replace the fixed 50-member limit with an optional `memberLimit`, enforced by a transaction so simultaneous joins cannot exceed it.

## Required context
- Follows Spec section 1.2: keeps working for current members, and a regression test is written first.
- `functions/src/events/joinEvent.ts` and `lib/app/features/dashboard/presentation/widgets/join_event_sheet.dart`.
- `memberLimit` caps logins. `capacity` is a separate setting, added in #59.

## Acceptance criteria
- [x] `memberLimit` caps how many people can log in to an event. It is optional and off by default, and no value means unlimited.
- [x] The fixed 50-member limit is gone.
- [x] Joining uses a transaction on `memberCount`, so simultaneous joins cannot exceed the limit.
- [x] A test runs 8 joins at one place remaining and must admit exactly 1.
- [x] Existing events have a correct `memberCount`.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenarios FND-06, S-01 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- Requirements: 12, 55
- Scenarios: FND-06, S-01
- Interview Ledger: L7, L18

## Blocked by
- #48 Stage 1.1: Backend tests in CI and general acceptance suite
