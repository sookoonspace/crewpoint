# Pull request #257: feat(i18n): add the translation pipeline and language choice

- **State:** merged
- **Opened:** 2026-11-22 by sookoonspace
- **Closed:** 2026-11-22
- **Merged:** 2026-11-22
- **Branch:** `feat/i18n-pipeline`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/257

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #236 (Spec #233, Reqs 55–59b).

## What changed
- **gen-l10n**: `l10n.yaml`, `lib/l10n/app_en.arb` / `app_gu.arb` (generated into the gitignored `lib/l10n/gen/`), `flutter_localizations`, `intl` ^0.20.3. The language group is the first translated group; untranslated groups stay the hand-written English.
- **Completeness**: every English key needs a Gujarati one or a reason in `lib/l10n/english_only.json` (`test/i18n/arb_completeness_test.dart`).
- **Language choice**: `appLanguageProvider` keeps it on the device (`language_v1`), saves it to `users/{uid}.language` after sign-in through `ILanguageAccountStore` (the server reads it for emails), and adopts the account's language on a device with none.
- **`LanguageSwitch`** (English / ગુજરાતી) on the sign-in screen and Profile. `context.strings` reads the language without subscribing (safe in `initState`), and `AppLanguageRebuilder` rebuilds the tree on a change while keeping state.
- **Fonts**: Noto Sans Gujarati loads at runtime through `gujaratiFontProvider` / `IFontLoader` only when Gujarati is chosen, from plain assets so the web fetches it only then. An 8 KB `GujaratiLabel` subset covers the switch's own label. Every text style lists both in `CpType.scriptFallback`.
- **Spelling**: draft list in `docs/i18n/gujarati_terms.json` and `gujarati-terms.md` (`reviewed: false`, awaiting the owner's review), checked by `test/i18n/gujarati_spelling_test.dart`. English strings are checked by cspell in CI (`cspell.json`).

## Verification
- `flutter analyze`: no issues. `dart run custom_lint`: no issues.
- `flutter test`: 1,686 passed, 5 skipped.
- `flutter test test_acceptance/`: no finished scenario red. The remaining reds (A-03 content, J-09, K-03, U-01/U-02, U-03) are planned gaps for later Work Items.
- Gujarati at 320 px with 200% text, light and dark, with the real font (`test/i18n/language_switch_test.dart`).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
