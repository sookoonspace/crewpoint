# Issue #81: Stage 1.7: Sessions and venues

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-11
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/81

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Let organizers build a multi-day schedule of sessions across venues, and edit times as plans change.

## Required context
- `lib/app/core/database/app_database.dart`: new mirrored tables need a Drift bump, a migration test, the `kIsWeb` fork, and teardown via `ref.onDispose`.
- Times follow #63.
- Since #59, `venues` holds `{id, name, address}` on the event, edited on the settings screen. Add map link, directions and "to be announced" here. A-01 is finished with this item, once venues are complete, so add it to the finished list then.

## Acceptance criteria
- [x] `sessions` hold title, start, end, venue, type (free text with suggestions), tags, capacity and eligibility.
- [x] Schedules span several days, with day and venue grouping.
- [x] Placeholder times can be flagged as "to be confirmed".
- [x] Venues hold address, map link and directions, and locations may be "to be announced".
- [x] Editing needs `schedule.edit`, and every member can read the published schedule.
- [x] The `schedule` and `schedule/:sessionId` routes exist.
- [x] Module-off and status rules apply to the new paths.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenarios A-01, A-02, A-05, GAP-WED-12 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 20
- Requirements: 48-49, 78a (`schedule`, `schedule/:sessionId`)
- Technical Decisions: 5, 6
- Scenarios: A-01, A-02, A-05, GAP-WED-12

## Blocked by
- #63 Stage 1.3: Event time zones
- #66 Stage 1.4: Cutover to permissions
