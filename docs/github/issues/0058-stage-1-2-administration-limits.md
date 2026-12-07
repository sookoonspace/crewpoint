# Issue #58: Stage 1.2: Administration limits

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-04
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/58

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Limit who can remove whom, require a transfer before an owner leaves, and lock currency once an event has money.

## Required context
- Approved with the Work Item proposal (2026-11-03): permissions that do not exist until #66 are treated as owner or admin until that cutover, then #66 moves the check to the named permission.
- Follows Spec section 1.2: keeps working for current members, and a regression test is written first.
- `functions/src/events/removeEventMember.ts` and `member_management_screen.dart`.
- Co-owners and transfer arrive in #69. Until then, only the owner can remove an admin, and an owner cannot leave.

## Acceptance criteria
- [x] Removing a member needs `members.manage`.
- [x] Only an Owner or Co-owner can remove someone with `members.manage`.
- [x] Owners can only leave after transferring ownership.
- [x] Currency cannot change once an event has any expense or charge, on the server and in the UI.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenario FND-12 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- Requirements: 17
- Scenarios: FND-12

## Blocked by
- #48 Stage 1.1: Backend tests in CI and general acceptance suite
