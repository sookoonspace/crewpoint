# Issue #59: Stage 1.3: Event configuration and settings screen

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-04
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/59

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Add the new event fields with defaults so a new event needs only a title, a personal organizer, `templateId` in place of `EventType`, and the event settings screen.

## Required context
- Approved with the Work Item proposal (2026-11-03): permissions that do not exist until #66 are treated as owner or admin until that cutover, then #66 moves the check to the named permission.
- `lib/app/features/dashboard/domain/models/` (`EventType`, `EventStatus`), `lib/app/features/dashboard/domain/event_type_emoji.dart`, `edit_event_screen.dart`, `lib/app/core/router/app_router.dart`, and `lib/app/core/database/app_database.dart` (schema v7).
- Any Drift bump adds a migration step and a `test/database/migration_vN_to_vN+1_test.dart`.
- Open Question 1: Stage 1 only adds the `organizer.verified` flag.
- Since #58, rules deny every client change to `currency`. If event settings let an organizer change it, add a callable that refuses once the event has any expense or charge (Req 17), and disable the control in the UI once that is the case.

## Acceptance criteria
- [x] Events gain `organizerId`, `timeZone`, `venues`, `currency`, `languages`, `status`, `modules`, `labels`, `settings`, `capacity` and `memberLimit`, with defaults so a new event needs only a title.
- [x] A personal organizer is created automatically for each user on first event creation. Legal name and tax ID wait for Stage 2.
- [x] `creatorId` stays as a read-only record of who created the event, and no permission check uses it once #66 lands.
- [x] `capacity` is how many people can attend, with or without an account. It is stored and the count is shown against it. Enforcement and waitlists wait for Stage 2.
- [x] `EventType` is replaced with `templateId`. The current values map to `blank`, keeping their names as display text only.
- [x] Anyone signed in may create events.
- [x] An `organizer.verified` flag exists, which the urgent rate limit reads, with no verification flow yet.
- [x] The `settings` route exists under `/dashboard/event/:eventId` and is visible only to `event.manage`. #60, #62 and #72 add status, modules and expense access to it.
- [x] Key on every interactive widget follows `domain.feature.action`.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenarios A-01, GE-07 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 6
- Requirements: 18, 18a, 18b, 21, 24, 78a (`settings`)
- Technical Decisions: 6
- Scenarios: A-01, GE-07
- Interview Ledger: L3, L8, L18

## Blocked by
- #51 Stage 1.2: createEvent callable and no added strangers
- #52 Stage 1.2: Urgent message limits and message size
