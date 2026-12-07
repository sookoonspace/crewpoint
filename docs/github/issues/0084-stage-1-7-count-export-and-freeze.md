# Issue #84: Stage 1.7: Count export and freeze

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-11
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/84

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Export counts and rosters, and let an authorised user lock counts on a date so suppliers get a stable number.

## Required context
- `IFileExporter`, `lib/app/core/services/file_export_service.dart`, `test/harness/recording_file_exporter.dart`, and the CSV helper from #55.

## Acceptance criteria
- [x] Counts and rosters export to CSV, with permissions enforced and any private fields excluded by default.
- [x] Formula cells are neutralised.
- [x] An authorised user locks counts on a date.
- [x] Later changes appear as a list of differences, and the frozen numbers remain available.
- [x] A robot journey covers counts and export.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenarios B-10, B-14 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 23-24
- Requirements: 53-54
- Testing Strategy: 2 (Robot journeys)
- Scenarios: B-10, B-14

## Blocked by
- #83 Stage 1.7: Server-calculated counts
