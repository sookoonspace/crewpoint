# Issue #63: Stage 1.3: Event time zones

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-05
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/63

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Display all dates in the event's time zone, and keep stored times correct across zones and daylight saving.

## Required context
- `lib/app/core/services/device_timezone.dart` (`IDeviceTimezone`) and `pubspec.yaml`.
- `pubspec.yaml` constraints carry the exact resolved version as the caret floor. The `analyzer` and `sqlite3_flutter_libs` holds stay.
- Since #59, `timeZone` is stored on every event and edited on the settings screen as a validated text field, because the zone list arrives with the `timezone` package. Replace it with a picker here. `createEvent` falls back to `UTC` for a zone the server does not know.

## Acceptance criteria
- [x] All dates display in the event's time zone, with the zone shown where a viewer's device differs.
- [x] Session times are stored in UTC along with the event's zone.
- [x] Date-only events stay on the chosen calendar date in every zone.
- [x] Times stay correct across daylight-saving changes.
- [x] The `timezone` package and its web data are added, with the exact resolved version as the caret floor.
- [x] Time logic uses `Clock` and is covered by unit tests, including a daylight-saving change.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenario GE-07 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 6
- Requirements: 23
- Technical Decisions: 10
- Scenarios: GE-07

## Blocked by
- #59 Stage 1.3: Event configuration and settings screen
