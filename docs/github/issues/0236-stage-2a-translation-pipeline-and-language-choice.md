# Issue #236: Stage 2A: Translation pipeline and language choice

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-22
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/236

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
Flutter gen-l10n ARB files (English and Gujarati) behind an `AppStrings` adapter so `context.strings` call sites stay as they are; a language choice (English / ગુજરાતી) on the event page before sign-in, kept on the device and then on `users/{uid}`; a Gujarati-capable font downloaded only when needed; the approved Gujarati spelling list with its CI check; and cspell on English strings. Screens built afterwards add Gujarati entries as they go; full translation of the path is #254.

## Required context
- Spec #233 Req 55, 56, 59, 59a; Technical Decision 7; Testing Strategy 8.
- `lib/app/core/i18n/app_strings.dart` (shaped for an ARB-backed adapter), CLAUDE.md UI conventions.
- `pubspec.yaml`: new packages carry their exact resolved version as the caret floor.

## Acceptance criteria
- [x] gen-l10n is configured with English and Gujarati ARB files, and `context.strings` resolves through them with no call-site changes; a test fails if an English key is missing from the Gujarati file without an explicit English fallback.
- [x] A person can choose English or ગુજરાતી before signing in; the choice is kept on the device, saved to `users/{uid}` after sign-in, and used for their emails (Req 56).
- [x] Gujarati renders correctly on web and in the app with a bundled Gujarati font that downloads only when Gujarati is chosen or the event's default language is Gujarati; English visitors never download it (Req 59).
- [x] `docs/i18n/gujarati-terms.md` and its data file list English term, approved Gujarati spelling and known wrong spellings, starting with દેરોદ (approved) / ડેરોડ (wrong), the registration path's words (actions, statuses, Yes / No / Maybe, days and months), the `GLOSSARY.md` terms and the convention's names (Req 59a).
- [x] CI fails when a known wrong spelling appears in the Gujarati ARB file, templates, labels, email templates, seed data or fixtures, or when a Gujarati string spells a listed term another way (Req 59a, A-03).
- [x] cspell runs on English strings in CI (Testing Strategy 8).
- [x] Widget tests: the language switch, and a screen rendered in Gujarati at 320 px with 200% text.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 8
- Requirements: 55, 56, 59, 59a
- Technical Decisions: 7
- Testing Strategy: 3, 8
- Interview Ledger: L13, L31

## Blocked by
None - ready to start
