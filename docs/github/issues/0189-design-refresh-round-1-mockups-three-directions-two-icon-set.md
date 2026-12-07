# Issue #189: Design refresh: Round 1 mockups (three directions, two icon sets)

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/189

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #186

## What to build
Static HTML mockups of the Event home in the three style directions, exported to PNG, plus the same screen shown with each of the two icon sets, so the owner can choose a direction and an icon set before any app code changes.

## Required context
- Spec #186 Req 4–6, 9, 10, 12 and the reference shots in its Notes.
- Current Event home: `lib/app/features/dashboard/presentation/event_dashboard_screen.dart` (what the screen shows today).
- Current palette and type for comparison: `lib/app/core/constants/app_colors.dart`, `app_typography.dart`.

## Acceptance criteria
- [x] `docs/design/mockups/` holds one HTML source and one PNG per screen, in light and dark, phone width 390 px.
- [x] Three directions on the Event home only:
  - **Slate and sage:** white, slate grey text, a deeper sage accent.
  - **Ink and indigo:** white, near-black text, a muted indigo accent, like the MeetCraft reference without gradients.
  - **Warm neutral:** off-white, charcoal, a toned-down terracotta accent.
- [x] Every direction keeps the CrewPoint name and logo shape and Inter for text, uses exactly one accent colour, uses status colours only for status (green paid or done, amber due, red overdue), has no gradients, no illustrations and no cream background. Headings are Inter or Inter Display.
- [x] The Event home is also shown with Material Symbols Outlined and with Lucide icons.
- [x] Colour and type values are written as named values in the HTML, so the chosen direction can become the token file (Technical Decision 8).
- [x] All mockups are published together as one private page the owner can open on a phone and share.
- [x] The owner's choice of direction and icon set is recorded in Spec #186 (and `ai_specs/design-refresh-spec.md`) as a new Interview Ledger record.

## Covers
- User Stories: 1
- Requirements: 4, 5, 6, 9, 10, 12
- Technical Decisions: 8
- Interview Ledger: L1, L2, L9, L20

## Blocked by
None - ready to start

## Comments

### sookoonspace on 2026-11-18

Done in #210: Slate and sage with Lucide icons chosen (ledger L22).
