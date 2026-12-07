# Issue #194: Design refresh: responsive shell and list and detail

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/194

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #186

## What to build
The app shell and a route-driven list-and-detail layout in the design system, so phone, tablet and laptop widths each get the agreed layout.

## Required context
- Spec #186 Req 21–24; Technical Decision 9.
- `lib/app/core/widgets/responsive_shell.dart` (switches at 840 px), `content_max_width.dart`, `Breakpoints` (now in the design system).
- Router conventions: `lib/app/core/router/app_router.dart` (router built once, `refreshListenable`).
- Approved laptop mockups in `docs/design/mockups/`.

## Acceptance criteria
- [x] The shell lives in `lib/app/core/design/` and uses only tokens and components.
- [x] Under 840 px: one column with bottom navigation; from 600 to 839 px the content is capped at a comfortable width and centred.
- [x] From 840 px: a left sidebar replaces the bottom bar.
- [x] A list-and-detail component: from 840 px, tapping a row opens it in a right-hand panel instead of a new page.
- [x] With nothing selected, the panel shows a quiet prompt (for example "Select a {participant} to see details", words from `event.words`).
- [x] The route is the source of truth: a detail route opens the list with that row selected, and back and shared links work.
- [x] Narrowing below 840 px turns an open detail into a full page; widening returns to the split.
- [x] Switching rows with unsaved edits in the panel asks first.
- [x] Widget tests at 375, 744 and 1280 px cover each of the above.
- [x] Quality floor (Req 45, 46): tap targets at least 48 px, text at 200% without clipping, dark mode works, status shows icon and colour together, all text through `context.strings`, general concepts through `event.words`, naming guardrail passes.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass, using seams and fakes only; no test initialises Firebase or touches a real project.
- [x] Merges after CI; reaches dev only with the owner's approval for that deploy. Stg and prod wait (Spec Req 3).

## Covers
- User Stories: 7
- Requirements: 21, 22, 23, 24
- Technical Decisions: 9
- Interview Ledger: L6, L16, L17

## Blocked by
#192
