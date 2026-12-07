# Pull request #231: refactor(design): remove the old style sources and switch the guard on (#208)

- **State:** merged
- **Opened:** 2026-11-20 by sookoonspace
- **Closed:** 2026-11-20
- **Merged:** 2026-11-20
- **Branch:** `feat/finish-design-migration`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/231

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
The last Design-refresh Work Item. Every style value and visual widget now comes from `lib/app/core/design/`, and the guard checks every file with no temporary list. Screens look and behave as before.

- **Old constants:** `AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppSizes`, `AppDurations` and `AppIcons` are deleted. `core/constants/` keeps only `app_assets.dart`.
- **Old widgets:** the 26 core widgets that no screen used anymore are deleted with their tests, including `PrimaryButton`, `CustomTextField`, the `forms/` kit, `SettingsRow`, `StatTriplet`, `StatusBadge` and `FormCardShell`.
  - The currency parser moves to `core/format/currency_input.dart`, and its tests come with it.
- **Remaining pieces moved over:**
  - The router's error page, event-not-found and module-off states use `CpEmptyState`, and their text goes through `context.strings`.
  - `MoneyText` reads the tokens. No screen coloured amounts by direction, so `MoneySign` is gone.
  - The foreground push banner uses `CpButton`.
  - PDF page margins, gaps and font sizes live in `CpPdfTheme`.
- **Guard:** `notYetMigrated` is removed. Only `listedExceptions` remains, and it is empty.
- **Docs:**
  - `docs/design/design-system.md` adds search and filters, the save bar and `CpButton.leading`, fixed and PDF colours, and the screen patterns. The guard section is updated.
  - The mockups README marks the mockups as superseded by the code (Req 19).
  - CLAUDE.md's "UI conventions" section is rewritten.

## Tests
- `flutter analyze`: no issues. `dart run custom_lint`: no issues. The naming guardrail passes.
- `flutter test`: 1,657 passed. The count drops from 1,766 because the deleted widgets' tests are gone.

After this merges, the remaining step is the owner's full Stage 1 test on dev (Req 1). That needs a dev deploy, which waits for the owner's go-ahead.

Closes #208

🤖 Generated with [Claude Code](https://claude.com/claude-code)
