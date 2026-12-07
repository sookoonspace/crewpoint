# Issue #51: Stage 1.2: createEvent callable and no added strangers

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-04
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/51

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Create events only through a `createEvent` callable, with the caller as Owner, so nobody can be listed as a member without their own action. #89 extends it with template data.

## Required context
- Follows Spec section 1.2: keeps working for current members, and a regression test is written first.
- `lib/app/features/dashboard/data/event_repository.dart`, `create_event_screen.dart`, `functions/src/events/joinEvent.ts`, the events block in `firestore.rules`, and `test/journeys/create_event_journey_test.dart`.
- Until #66, the callable writes today's array shape.

## Acceptance criteria
- [x] Events are created only through the `createEvent` callable, with the caller as Owner.
- [x] Rules deny direct client creation of events.
- [x] Nobody can be listed as a member without their own action through the join flow or a permitted role assignment.
- [x] A failed creation leaves nothing behind.
- [x] Creation needs a connection. Without one, the form keeps what was entered, and explains and offers retry.
- [x] A client attempt to add a stranger as a member is rejected in emulator tests.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenario FND-03 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 26
- Requirements: 9, 63a (base)
- Technical Decisions: 5, 7
- Scenarios: FND-03

## Blocked by
- #48 Stage 1.1: Backend tests in CI and general acceptance suite
