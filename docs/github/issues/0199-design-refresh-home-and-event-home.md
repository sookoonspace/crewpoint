# Issue #199: Design refresh: Home and Event home

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-19
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/199

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #186

## What to build
The event list and the Event home in the new look, with the Event home as a dashboard grid on laptops.

## Required context
- Spec #186 Req 14, 23, 43, 45, 46.
- `dashboard_screen.dart`, `event_dashboard_screen.dart`, `lib/app/core/widgets/event_tile.dart`, `task_progress_summary.dart`, `stat_triplet.dart`.
- Approved Home, Event home and Event home dashboard mockups in `docs/design/mockups/`.
- The cover banner from the cover photo Work Item.

## Acceptance criteria
- [ ] Home and Event home match the approved mockups in light and dark.
- [ ] From 840 px the Event home is a dashboard grid: summary cards in two or three columns, the next sessions and open tasks side by side.
- [ ] The cover banner (or the no-photo banner) heads the Event home; the event list card shows the thumbnail.
- [ ] The screens use only design-system components and tokens (Req 14); their files are removed from the guard test's temporary list.
- [ ] Existing journey tests keep passing, with selectors changed only where a widget's key must change (Testing Strategy 8); every new interactive widget has a `domain.feature.action` key.
- [ ] Quality floor (Req 45, 46): tap targets at least 48 px, text at 200% without clipping, dark mode works, status shows icon and colour together, all text through `context.strings`, general concepts through `event.words`, naming guardrail passes.
- [ ] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass, using seams and fakes only; no test initialises Firebase or touches a real project.
- [ ] Merges after CI; reaches dev only with the owner's approval for that deploy. Stg and prod wait (Spec Req 3).

## Covers
- User Stories: 7, 9
- Requirements: 14, 23, 43, 45, 46
- Testing Strategy: 8, 9
- Interview Ledger: L6

## Blocked by
#194, #198
