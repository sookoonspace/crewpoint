# Issue #60: Stage 1.3: Status lifecycle

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-04
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/60

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Add the five event statuses with their access rules, automatic changes on a schedule, and the mapping for existing events.

## Required context
- Approved with the Work Item proposal (2026-11-03): permissions that do not exist until #66 are treated as owner or admin until that cutover, then #66 moves the check to the named permission.
- `EventStatus` in `lib/app/features/dashboard/domain/models/`, `firestore.rules`, and `functions/src/events/onTaskDueScheduled.ts` as an example of a scheduled function.
- #65 carries the status mapping into the migration script.

## Acceptance criteria
- [x] Status values are exactly `draft`, `published`, `live`, `ended`, `archived`.
- [x] `draft` is visible only to `event.manage`, and nobody can join.
- [x] `published` is visible to members and open to joining. An organizer moves an event here.
- [x] `live` is set automatically from the start time, in the event's time zone. An organizer can also set it by hand.
- [x] `ended` is set automatically after the end time, or by hand. Settlements, expenses and chat stay open, and everything else is read-only except to `event.manage`.
- [x] `archived` is set by hand and read-only for everyone. `event.manage` can restore it.
- [x] Events without dates stay in their current status until changed by hand.
- [x] The mapping turns `active` into `ended` if the end date has passed, or else `published`, and `archived` stays `archived`.
- [x] Automatic changes run on a schedule with a clock seam.
- [x] Rules enforce read-only states on the server.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenario GE-08 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 7
- Requirements: 19
- Scenarios: GE-08
- Interview Ledger: L20

## Blocked by
- #59 Stage 1.3: Event configuration and settings screen
