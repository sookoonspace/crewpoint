# Pull request #213: feat(design): add the design system tokens, theme and guard (#191)

- **State:** merged
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Merged:** 2026-11-18
- **Branch:** `feat/design-system-foundation`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/213

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #191 (Spec #186).

## What
- **Tokens** in `lib/app/core/design/`, read with `context.cp`:
  - Colours (Slate and sage, light and dark), type (Inter, with Inter Display for headings), spacing, radius, sizes, motion and shadows, all as `ThemeExtension`s.
  - The raw values sit in `tokens/palette.dart` and `tokens/scale.dart`, so a brand colour or font is a one-line change.
- **Icons:** the Lucide set, used only through `CpIcons`. Glyphs are constants rather than theme values, because they never differ between light and dark and `const Icon(...)` keeps icon tree-shaking.
- **Theme:** `CpTheme.light()/dark()` builds `ThemeData` only from the tokens and replaces `AppTheme`. Platform behaviours (back swipe, date pickers, haptics) stay native.
- **Fonts:** Inter 4.1 is bundled under `assets/fonts/` (OFL). `google_fonts` is removed, so nothing fetches fonts at runtime, in tests or in the app.
- **Old constants:** `AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppSizes`, `AppDurations` and `AppIcons` become deprecated forwarders to the tokens.
  - Unmigrated screens keep compiling and already show the new palette and icons.
  - `deprecated_member_use_from_same_package` is ignored until #208 deletes the forwarders.
- **Moved files:** `breakpoints.dart`, `wcag.dart` and the PDF theme (now `CpPdfTheme`, read from the palette) move into `design/`.
- **Guard test** (`test/design/design_guard_test.dart`):
  - Flags the L18 list: `Color(0x…)`, `Colors.…`, `GoogleFonts`, `fontFamily:`, bare non-zero numbers in `EdgeInsets`/`SizedBox`/`BorderRadius`/`Radius`, and `Card`, `ListTile`, chips and buttons.
  - Lists the 92 files not yet migrated. A file not on that list fails the test, and so does a listed file that is already clean.

## Worth a look
- **Done green:** the light value is `#2B774B`, slightly darker than the mockup's `#2E7D4F`. The new contrast test showed "Done" chip text was 4.39:1 on its tint, below the 4.5:1 AA minimum.
- **Unmigrated screens:** they get the new colours, Inter and Lucide icons straight away. Layouts change only as each screen is rebuilt.

## Checks
- `flutter analyze`, `dart run custom_lint`: no issues.
- `flutter test`: 1591 passed.
- `test_acceptance`: the same four planned gaps as `main` (A-03, J-09, K-03, U-03), none of them in `finished_scenarios.json`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
