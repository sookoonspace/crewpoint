# Issue #76: Stage 1.6: Custom fields and categories

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-09
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/76

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Let organizers add custom fields with visibility levels, and define categories per event, including rule-based ones.

## Required context
- Private fields use the `private` documents from #75.
- Keep category and age logic in pure, unit-tested code.

## Acceptance criteria
- [x] Custom fields support at least text, number, date, single choice, multiple choice and yes/no, plus required, per-participant or per-group, and a visibility level.
- [x] Private fields are stored in `private`.
- [x] Reports show age bands rather than birth dates unless a viewer has `participants.readPrivate`.
- [x] Categories are defined per event, and can be derived by a rule such as age on a date.
- [x] Convention boundary: age 17 on event start is a child and age 18 an adult.
- [x] The `fields` route exists, and the roster filters by category and field.
- [x] Unit tests cover category and age rules, and emulator tests cover field visibility.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenarios GE-04, GAP-WED-14, Z-01 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 16
- Requirements: 41-42, 78a (`fields`)
- Testing Strategy: 2 (Unit)
- Scenarios: GE-04, GAP-WED-14, Z-01

## Blocked by
- #75 Stage 1.6: Participants, groups and roster

## Comments

### sookoonspace on 2026-11-09

Done in #140 (server) and #141 (app).

- **Fields:** all six types, required, per person or per group, standard or private. Private answers are stored in `private`.
- **Categories:** stored in `settings.categories`, with age rules counted on the event's first calendar day (17 is a child, 18 an adult). The app stores the age band on the person, so the roster and reports show it rather than the birth date.
- **Fields screen and roster:** the `fields` route exists, and the roster filters by group, category and answer. One fixed set of indexes covers any custom field, through `filterTags`.
- **GAP-WED-14** is finished and on the CI list. GE-04 (counts and export) and Z-01 (reports) finish with #77.
