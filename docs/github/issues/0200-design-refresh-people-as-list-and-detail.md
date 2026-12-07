# Issue #200: Design refresh: People as list and detail

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-19
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/200

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #186

## What to build
The roster, group sheets and group picker in the new look, with People as list and detail on laptops.

## Required context
- Spec #186 Req 14, 23.
- `roster_screen.dart`, `group_sheets.dart`, `GroupPickerSheet`, `link_requests_screen.dart` count banner, route `people/:participantId`.
- Approved People and People list-and-detail mockups.

## Acceptance criteria
- [ ] People matches the approved mockups.
- [ ] From 840 px, People uses the list-and-detail component: `people/:participantId` opens the roster with that person selected on the right; the empty panel shows the quiet prompt; narrowing turns it into a full page; switching with unsaved edits asks first.
- [ ] Filters (group, answer), search, paging and the linked adult's "Your {group}" header keep working.
- [ ] The screens use only design-system components and tokens (Req 14); their files are removed from the guard test's temporary list.
- [ ] Existing journey tests keep passing, with selectors changed only where a widget's key must change (Testing Strategy 8); every new interactive widget has a `domain.feature.action` key.
- [ ] Quality floor (Req 45, 46): tap targets at least 48 px, text at 200% without clipping, dark mode works, status shows icon and colour together, all text through `context.strings`, general concepts through `event.words`, naming guardrail passes.
- [ ] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass, using seams and fakes only; no test initialises Firebase or touches a real project.
- [ ] Merges after CI; reaches dev only with the owner's approval for that deploy. Stg and prod wait (Spec Req 3).

## Covers
- User Stories: 7, 9
- Requirements: 14, 23, 45, 46
- Testing Strategy: 8, 9
- Interview Ledger: L6, L17

## Blocked by
#194, #196, #197
