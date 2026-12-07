# Issue #83: Stage 1.7: Server-calculated counts

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-11
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/83

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Calculate counts per session and per event in a function, stored in a `stats` document, so devices never need the whole roster.

## Required context
- `test_acceptance/fixtures/` (renamed by #48), and section 4 of `docs/testing/CREWPOINT_CONVENTION_TEST_v3.md` for the per-meal table.
- The before-merge, walk-in and post-event rows of section 4 belong to Stages 2 and 5.

## Acceptance criteria
- [x] Counts per session and per event, by category and by any custom field, are calculated by a function and stored in a `stats` document with a last-updated time.
- [x] Counts are recalculated after changes, using the attendance policy plus stored exceptions.
- [x] The screen, at the `counts` route, shows when counts were last updated and needs `counts.read`.
- [x] With F1–F7 loaded and F8 cancelled through re-import, and with F10 absent because merging is Stage 2, the fixture produces: 7 groups, 16 adults, 10 children, 26 people; 18, 2 and 6 by diet; 7 kids activity sign-ups; and the full section 4 per-meal table for M1–M8.
- [x] `capacity` shows the count against it, using these counts.
- [x] Unit tests cover count logic.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenarios B-04, B-05, GE-04 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 23
- Requirements: 52, 52a, 78a (`counts`)
- Technical Decisions: 8
- Scenarios: B-04, B-05, GE-04

## Blocked by
- #76 Stage 1.6: Custom fields and categories
- #77 Stage 1.6: Roster import
- #82 Stage 1.7: Attendance policies and personal agenda
