# Pull request #15: fix(tasks): task detail dark-mode pass

- **State:** merged
- **Opened:** 2026-06-12 by sookoonspace
- **Closed:** 2026-06-12
- **Merged:** 2026-06-12
- **Branch:** `fix/task-detail-dark-mode`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/15

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary

Closes `ai_specs/task-detail-dark-mode-spec.md`. Two focused dark-mode fixes on the per-event task detail screen, flagged in the 2026-06-11 QA pass (`docs/ui_screenshots/issues_06_11_2026/IMG_1874.PNG`).

## Changes

- **`_StatusBadge` is theme-aware** (Phase 1) — `todo` state now branches on `Theme.brightness`. Dark mode uses `(colorScheme.onSurfaceVariant, colorScheme.surfaceContainerHighest)`; light mode keeps the original `(charcoal, lightGrey)` for visual continuity. `inProgress` + `done` unchanged. Added stable Key `tasks.detail.statusBadge`.
- **`CheckboxThemeData` added to both themes** (Phase 2) — dark uses `sageLight` fill + `charcoalDark` ✓ + `lightGrey` 2-px outline; light uses `sage` + `white` + `charcoal` for parity (locks the look against future Material defaults). Strike-through text on completed checklist items was already routed through `colorScheme.onSurfaceVariant` — added a regression-lock test.

## Testing

- [x] `flutter analyze` clean (sole pre-existing `experimental_member_use` warning).
- [x] `flutter test` — 846 / 846 passing. 13 new tests across 3 files: 5 status-badge tests (`task_detail_screen_test.dart`), 4 checkbox-theme tests (new `checkbox_theme_test.dart`), 4 strike-through lock-in tests (new `checklist_editor_test.dart`).
- [x] AA contrast (4.5:1) verified for the dark-mode `todo` pill via `expectAaContrast` from the existing `wcag_contrast.dart` helper.
- [ ] **Manual visual smoke on iPhone 12 mini sim in DARK mode**: status pill reads cleanly against the navy surface; checked checkboxes show a visible ✓ on sage; unchecked checkboxes have a visible outline; completed items strike-through is legible.
- [ ] **Manual visual smoke on iPhone 12 mini sim in LIGHT mode**: no regression — pill / checkboxes / strike-through look the same as before.

## Implementation notes

- `_StatusBadge` uses an explicit `Brightness` switch instead of a uniform `colorScheme` mapping. Light mode's pre-existing `(charcoal, lightGrey)` doesn't exactly match the theme's `colorScheme.onSurfaceVariant` / `surfaceContainerHighest` pair, so a uniform routing would have shifted light-mode visuals subtly. The branch preserves light mode pixel-for-pixel and only changes dark.
- Theme construction tests use `testWidgets` (not `test`) because `AppTypography.textTheme` calls GoogleFonts at theme-construction time and needs the Flutter test binding.

## Stacked-PR cleanup

This PR was originally stacked on the now-merged `fix/ui-polish-2026-06-08` (PR #13). Rebased onto `main` after both PR #13 + PR #14 merged. Two port commits (FAB clearance + Upcoming/Past centring) were skipped during rebase because their identical fixes already landed via PR #14.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
