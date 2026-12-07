# Issue #56: Stage 1.2: Complete deletion

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-04
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/56

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Make account and event deletion remove everything they should, while keeping shared ledgers balanced.

## Required context
- Follows Spec section 1.2: keeps working for current members, and a regression test is written first.
- `functions/src/account/deleteUserAccount.ts` and `functions/src/events/deleteEvent.ts`. #78 adds participant data, and #69 adds owner succession.

## Acceptance criteria
- [x] Account deletion removes `chatReads` and `eventMutes`.
- [x] In shared records, it replaces the user ID in expense splits, `involvedUids`, `createdBy` and `completedBy` with one anonymous ID per person per event.
- [x] A ledger still balances after deletion, and two deleted people are never merged.
- [x] Event deletion also removes checklists, new subcollections, and members' per-event personal documents.
- [x] Emulator tests prove deletion completeness.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenarios FND-08, Z-04 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 28
- Requirements: 14
- Scenarios: FND-08, Z-04

## Blocked by
- #48 Stage 1.1: Backend tests in CI and general acceptance suite
