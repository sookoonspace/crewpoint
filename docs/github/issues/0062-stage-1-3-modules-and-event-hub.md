# Issue #62: Stage 1.3: Modules and event hub

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-05
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/62

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Let organizers turn modules on and off, and make the event screen a hub of the enabled modules.

## Required context
- Approved with the Work Item proposal (2026-11-03): permissions that do not exist until #66 are treated as owner or admin until that cutover, then #66 moves the check to the named permission.
- `lib/app/features/dashboard/presentation/event_dashboard_screen.dart`, `lib/app/core/constants/` (`Breakpoints`), `global_inbox_provider.dart`, and `global_balance_ledger_provider.dart`.
- Agenda arrives in #82. Until then, the hub shows enabled modules only.

## Acceptance criteria
- [x] Turning a module off hides its screens and entry points, and its server paths reject writes.
- [x] Its data is kept, and comes back when turned on.
- [x] The global Tasks, Chat and Budget tabs leave out that event's data for that module.
- [x] The event screen shows one entry per enabled module plus Agenda, in a list that scrolls at 375 px and a grid from 840 px.
- [x] Settings is visible only to `event.manage`.
- [x] Back returns to the event screen, cancel discards with the confirmation in Req 73, and a person who loses access goes to the event list as in Req 76.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenario GE-02 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 5
- Requirements: 22, 78b
- Scenarios: GE-02

## Blocked by
- #59 Stage 1.3: Event configuration and settings screen
