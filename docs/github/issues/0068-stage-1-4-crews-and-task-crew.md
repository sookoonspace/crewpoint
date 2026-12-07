# Issue #68: Stage 1.4: Crews and task crew

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-08
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/68

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Let organizers create crews and assign members, and let tasks belong to a crew.

## Required context
- `lib/app/features/tasks/domain/models/task.dart`, `lib/app/features/tasks/data/task_repository.dart`, and `test/journeys/tasks_filter_sort_group_journey_test.dart`.
- A new task field needs a Drift bump with a migration test.

## Acceptance criteria
- [x] A Crews screen at the `crews` route has loading, empty, error and permission-denied states.
- [x] Organizers create crews and assign members. `crewIds` is kept on the member document by server code.
- [x] Tasks gain optional `crewId`, shown and filterable when crews are in use.
- [x] Tasks keep owner, due date, status and the overdue filter.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenario H-02 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 11
- Requirements: 33 (Crews), 72, 78a (`crews`)
- Technical Decisions: 6
- Scenarios: H-02

## Blocked by
- #66 Stage 1.4: Cutover to permissions

## Comments

### sookoonspace on 2026-11-08

Done in #125 (crews and their callables, task crew rule) and #126 (Crews screen, task crew picker, filter and grouping, Drift v12). H-02 is on the finished list. Not deployed to dev yet.
