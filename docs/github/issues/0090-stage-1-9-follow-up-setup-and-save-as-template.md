# Issue #90: Stage 1.9: Follow-up setup and save as template

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-12
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/90

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Offer skippable follow-up setup on larger templates, and let users save a configured event as their own template.

## Required context
- Templates from #89, and event settings from #59.

## Acceptance criteria
- [x] Other templates offer optional follow-up setup that can be skipped and completed later from Event settings.
- [x] Save-as-template copies configuration only, and never people, money or messages.
- [x] Saved templates belong to the user who created them.
- [x] A test proves that no people, money or messages are copied.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenario GE-06 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 3
- Requirements: 64-65
- Scenarios: GE-06

## Blocked by
- #89 Stage 1.9: System templates and picker
