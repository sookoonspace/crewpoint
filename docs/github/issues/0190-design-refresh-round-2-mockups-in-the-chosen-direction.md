# Issue #190: Design refresh: Round 2 mockups in the chosen direction

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/190

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #186

## What to build
Mockups of the most-used screens, phone and laptop, in the direction and icon set chosen in Round 1, approved by the owner as the agreed look.

## Required context
- Spec #186 Req 4, 5, 7, 8, 11, 19 and 23 (laptop layout) and the Round 1 decision.
- Screens being mocked: `dashboard_screen.dart`, `event_dashboard_screen.dart`, `roster_screen.dart`, `participant_screen.dart`, `schedule_screen.dart`, `event_tasks_page.dart`, `event_budget_page.dart`, `template_picker_screen.dart`.
- Custom field types: `lib/app/features/participants/domain/models/custom_field.dart`.

## Acceptance criteria
- [x] Nine phone screens (390 px), light and dark, HTML plus PNG in `docs/design/mockups/`: Home (event list), Event home, People (roster), New group, Person form, Schedule (day), Tasks, Budget and Create event (template picker).
- [x] The Person form covers every field type in use: text, the adult or child switch, a date, the group picker, single and multiple choice, yes or no, custom questions, a private section, the save bar and error states.
- [x] The New group mockup shows the group name, group answers, person cards with chips, "Same answers as {previous name}", "Add another person" and a missing required answer.
- [x] Two laptop screens: the Event home dashboard (summary cards in two or three columns, next sessions and open tasks side by side, left sidebar) and People as list and detail.
- [x] Event home shows the cover banner and the no-photo banner (accent colour with the event's icon).
- [x] No mockups for chat, settings, roles, counts or other admin screens.
- [x] The private page from Round 1 is updated with every Round 2 mockup.
- [x] The owner approves the set; the mockups are the agreed look until each screen is built (Req 19).

## Covers
- User Stories: 2
- Requirements: 4, 5, 7, 8, 11, 19
- Interview Ledger: L2, L6

## Blocked by
#189
