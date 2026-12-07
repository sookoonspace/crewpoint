# Issue #52: Stage 1.2: Urgent message limits and message size

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-04
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/52

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Gate urgent messages by permission, rate limit their pushes, and cap message size.

## Required context
- Approved with the Work Item proposal (2026-11-03): permissions that do not exist until #66 are treated as owner or admin until that cutover, then #66 moves the check to the named permission.
- Follows Spec section 1.2: keeps working for current members, and a regression test is written first.
- This means plain members lose urgent sending at this item, which matches the Participant preset in Req 26a.
- `functions/src/events/onUrgentMessageCreated.ts`, `functions/src/notifications/sendPush.ts`, and `lib/app/features/chat/`.

## Acceptance criteria
- [x] Sending an urgent message needs `chat.urgent`, on the server and in the UI.
- [x] Beyond a configurable rate per sender per event (default 5 per hour), the message is still saved but sends no urgent push, and the sender is told.
- [x] Message text is limited to 4,000 characters in rules and UI.
- [x] Backend time comparisons use a clock seam.
- [x] Tests use a mocked `firebase-admin/messaging` transport.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenario FND-04 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 26
- Requirements: 10
- Scenarios: FND-04

## Blocked by
- #48 Stage 1.1: Backend tests in CI and general acceptance suite
