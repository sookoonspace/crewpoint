# Issue #193: Design refresh: action and form components

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/193

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #186

## What to build
The design system's buttons, form fields, sheet and dialog, ready for the group screen and every form.

## Required context
- Spec #186 Req 13 (components), 21; Technical Decision 2.
- Widgets these replace later: `lib/app/core/widgets/` (`primary_button`, `destructive_button`, `custom_text_field`, `forms/`, `form_card_shell`, `dialog_overlay`, `segmented_filter_bar`, `reserved_checkmark_chip`).
- Approved Person form mockup in `docs/design/mockups/`.

## Acceptance criteria
- [x] Buttons: primary, secondary, text and destructive, each with a loading (busy) state that ignores taps.
- [x] Form fields: text, select, date, switch row and choice chips (single and multiple), each with label, required mark, help and error text.
- [x] Date fields open the platform's native date picker; haptics follow the platform (Req 21).
- [x] Sheet and dialog components that keep their text controllers alive until they close (the #185 crash).
- [x] Each component has widget tests, gallery entries in light, dark and 200% text, `design` goldens and a section in `docs/design/design-system.md`.
- [x] Components are plain widgets with no Riverpod or Firebase imports.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass, using seams and fakes only; no test initialises Firebase or touches a real project.
- [x] Merges after CI; reaches dev only with the owner's approval for that deploy. Stg and prod wait (Spec Req 3).

## Covers
- User Stories: 3
- Requirements: 13 (components), 18, 21
- Technical Decisions: 2
- Testing Strategy: 5, 9
- Interview Ledger: L3

## Blocked by
#192
