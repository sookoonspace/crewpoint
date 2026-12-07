# Issue #191: Design refresh: design system foundation (tokens, theme, guard test)

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/191

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #186

## What to build
The single home of the look: tokens and theme in `lib/app/core/design/`, built from the chosen direction, with the old constants forwarding to it and a guard test that stops new hard-coded style.

## Required context
- Spec #186 Req 13, 15, 16, 20; Technical Decisions 1, 3, 8; Testing Strategy 6.
- Today's style sources: `lib/app/core/constants/` (`app_colors`, `app_typography`, `app_spacing`, `app_radius`, `app_sizes`, `app_durations`, `app_icons`, `app_pdf_theme`, `wcag`, `breakpoints`) and `lib/app/core/theme/app_theme.dart`, `theme_mode_provider.dart`.
- The naming guardrail as the model for a plain Dart source-scanning test: `test_acceptance/naming_guardrail.dart`.
- `pubspec.yaml` for fonts and any icon package; CLAUDE.md rule on exact caret floors.
- The Round 1 decision (direction and icon set) in Spec #186's ledger.

## Acceptance criteria
- [x] Tokens live in `lib/app/core/design/` as `ThemeExtension`(s) read through `Theme.of(context)`: colours for light and dark, type scale, spacing, corner radius, shadows, motion (from `app_durations.dart`) and icons (from `app_icons.dart`), with the chosen direction's values. A brand colour or font is a one-line change.
- [x] A design-system theme builder makes light and dark `ThemeData` only from the tokens and replaces `AppTheme.light()` / `AppTheme.dark()`; light and dark differ only in token values.
- [x] The chosen icon set is reached only through icon tokens.
- [x] Inter (and Inter Display if chosen) is bundled as a font asset; tests turn off runtime font fetching.
- [x] `wcag.dart` and `breakpoints.dart` move into `lib/app/core/design/`; `app_pdf_theme.dart` moves there and reads the tokens, so exported PDFs match the app.
- [x] `AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppSizes`, `AppDurations` and `AppIcons` become deprecated forwarders to the tokens so unmigrated screens keep compiling; `app_assets.dart` stays in `lib/app/core/constants/`.
- [x] A guard test in `test/` (a plain Dart test) fails if code outside `lib/app/core/design/` uses `Color(0x…)`, `Colors.…`, `GoogleFonts`, `fontFamily:`, a number other than `0` inside `EdgeInsets`, `SizedBox`, `BorderRadius` or `Radius`, or `Card`, `ListTile`, `Chip`/`ChoiceChip`/`FilterChip`/`InputChip`, `ElevatedButton`, `FilledButton`, `OutlinedButton` or `TextButton`. Calculated sizes are allowed. Listed exceptions sit in the test.
- [x] Until the last screen moves, the guard test carries a temporary list of not-yet-migrated files; a file not on the list that breaks a rule fails the test.
- [x] Platform behaviours stay native (back swipe, date pickers, haptics); the theme is CrewPoint's own, not stock Cupertino or Material (Req 21).
- [x] Existing journey tests keep passing.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass, using seams and fakes only; no test initialises Firebase or touches a real project.
- [x] Merges after CI; reaches dev only with the owner's approval for that deploy. Stg and prod wait (Spec Req 3).

## Covers
- User Stories: 3
- Requirements: 13 (tokens, theme), 15, 16, 20, 21
- Technical Decisions: 1, 3, 8
- Testing Strategy: 6, 9
- Interview Ledger: L3, L18, L19, L20

## Blocked by
#190
