# Issue #89: Stage 1.9: System templates and picker

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-12
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/89

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Add the six system templates as data, make the first step of creation a picker, and give small events a fast path.

## Required context
- `createEvent` from #51, `lib/app/features/dashboard/presentation/create_event_screen.dart`, `test/robots/create_event_robot.dart`, and `pubspec.yaml` for the assets folder.
- Template files are the guardrail's only exception for event-specific words (Req 2).
- Since #59, `createEvent` always writes `templateId: 'blank'` and ignores any client value. Accept a validated template ID here. `eventType` is display text on older events only, and rules deny changing it or `templateId`.
- Since #60, new events start as `draft` (L23), including events from templates. Creation still has no further screens (Req 63), and the organizer is then offered "Publish and invite". PA-01's under-a-minute test covers creating the event.

## Acceptance criteria
- [x] System templates are data only, in versioned JSON files under `assets/templates/`, also read by functions, so they need no separate seeding per environment: Blank, Party, Wedding, Cricket tournament, Golf outing, Convention.
- [x] Each sets modules, labels, roles, fields, categories, attendance policy and settings.
- [x] Events keep a copy of what they were created with, so a later template version never changes an existing event.
- [x] The first step of creation is a picker, at `/dashboard/create`.
- [x] Choosing Party or Blank with only a title and date creates the event in under a minute on a phone, with no further screens.
- [x] `createEvent` creates the event, owner member, roles and template data together, so a failed creation leaves nothing behind.
- [x] Expense access defaults are **Everyone** for Party, Wedding and Blank, **Selected roles and people** with nobody selected for Convention, so that only people holding `money.read` have full access, and **Only people involved** for Cricket tournament and Golf outing. The admin can change this at any time.
- [x] Organizers can change anything after starting from a template.
- [x] Fixtures prove each template creates correctly with no code differences.
- [x] Robot journeys cover create from each template and the party fast path. Unit tests cover template validation.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenarios GE-06, PA-01 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 1-2
- Requirements: 38a, 62, 63, 63a, 66, 78a (`/dashboard/create`)
- Technical Decisions: 1
- Testing Strategy: 2 (Unit, Robot journeys)
- Scenarios: GE-06, PA-01
- Interview Ledger: L1, L2, L3, L15

## Blocked by
- #61 Stage 1.3: Label resolver
- #62 Stage 1.3: Modules and event hub
- #67 Stage 1.4: Role screens and invite carrying a role
- #72 Stage 1.5: Expense access setting
- #76 Stage 1.6: Custom fields and categories
- #82 Stage 1.7: Attendance policies and personal agenda
