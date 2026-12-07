# Pull request #6: feat(theme): System/Light/Dark switcher + Apple/Google SVG sign-in + themed-token migration

- **State:** merged
- **Opened:** 2026-05-27 by sookoonspace
- **Closed:** 2026-05-29
- **Merged:** 2026-05-29
- **Branch:** `tasks-tab-empty-state`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/6

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
- Add a user-controlled **System / Light / Dark** theme switcher in Profile, persisted via `SharedPreferences`, that drives `MaterialApp.themeMode` immediately and across relaunches.
- Replace the placeholder Material glyphs on the sign-in screen with the real **Apple + Google brand SVGs** (24 px, `flutter_svg`). Apple flips black ↔ white per theme brightness; Google stays multi-colour per brand guidelines.
- Migrate the app **end-to-end from hardcoded `AppColors.*` to `colorScheme` tokens** — scaffolds, AppBars, cards, settings rows, form fields, dropdowns, text fields, task tiles, conversation tiles, balance tile, stat triplet, screen header, section label, progress ring, segmented filter bar, skeleton placeholders, empty-state placeholder, sign-out sheet, and many feature screens. Dark mode is now visibly distinct from light mode.

## Why
User reported the app looked "stuck in light mode" — Phase 1's switcher worked but every screen hardcoded `AppColors.cream` / `charcoal` / `mediumGrey`, so the theme never visibly flipped. Subsequent rounds caught white cards in dark mode, near-invisible chat alert text, missing-glyph emoji boxes (the `?`-in-a-square placeholders), a `usersByIdProvider` cache bug that wedged the assignee label on "Unknown member", and a handful of smaller leaks.

## Changes by area

**Theme + persistence (Phase 1)**
- `themeModeProvider` (Riverpod, imperative — matches project pattern; not `@riverpod`) hydrating from `sharedPreferencesProvider` (override-driven so widget tests don't need real prefs).
- `ThemeSwitcherSheet` (public class, `RadioGroup<ThemeMode>` — post-Flutter-3.32 API).
- Inline `_ThemeRow` in Profile › Settings, later migrated to the extended `SettingsRow` in Phase 4.
- `main.dart` resolves prefs synchronously before `runApp` (no first-frame flash).

**Sign-in glyphs (Phase 2)**
- `flutter_svg: ^2.0.0` + `assets/images/auth/` (declared in `pubspec.yaml`).
- `SocialAuthButtons` renders SVG at `AppSizes.iconLg`; Apple resolves per brightness; `placeholderBuilder` falls back to a Material glyph on asset load failure.

**Empty-state grey-sliver fix (Phase 3)**
- `EmptyStatePlaceholder._buildFallbackIcon` color migrated `AppColors.lightGrey` → `colorScheme.onSurfaceVariant` — the actual root cause of the user-reported grey sliver on cream scaffold. Title + subtitle also themed.
- Per-screen `iconFallback` overrides (Dashboard → event, Tasks → check-circle, Chat → chat bubble, Budget → wallet, errors → error-circle, sign-in required → lock) so the boxes never read as "open on one side".
- TDD coverage with sentinel `Color(0xFFAA00AA)` injected into the ColorScheme to guarantee future regressions can't slip back to `AppColors.lightGrey`.

**Themed-token migration (Phase 4 + 4.5 + 4.6)**
- `AppTheme.light()` scaffold + appBar default flipped to `AppColors.cream` (matches what every screen overrode to).
- Stripped `backgroundColor: AppColors.cream` from ~25 screens (Scaffold + AppBar) so they inherit per theme.
- Bulk-migrated `color: AppColors.charcoal/darkGrey/mediumGrey` → `colorScheme.onSurface/onSurfaceVariant` across ~40 shared widgets + feature screens. `dart fix --apply` restored const where the analyzer could.
- White cards (Card / payment / debt / recent-expense / event-dashboard action tiles / Total Expenses card / Member management / Privacy dashboard / Skeleton placeholders) → `colorScheme.surfaceContainerHighest`.
- SignOutSheet fully themed (drag handle, lottie fallback, title, body, both buttons) — explicitly called out in the spec review as a known leak.
- ChatBubble high-priority + settlement message text fixed: white-on-pale-bg → fall through to `colorScheme.onSurface` so the user's own critical alert isn't invisible.
- `MessageBubble` `_isSettlement` + `isHighPriority` paths now produce readable text in both themes.
- EditProfileScreen Payment Method dropdown — dropped inline `fillColor`/`borderSide` overrides so it inherits `inputDecorationTheme`.

**Event-type icons (replaces unrenderable emoji)**
- `emojiForEventType` → `iconForEventType` returning Material `_outlined` icons (luggage / assignment / people / event_note). The 🏔️ / 📋 / 🎉 / 📌 set rendered as missing-glyph boxes via GoogleFonts on iOS Simulator.
- Greeting "Good morning, Alex 👋" → "Good morning, Alex" — same render bug.

**Provider cache fix (was breaking name resolution)**
- `usersByIdProvider`'s family parameter changed `List<String>` → sorted, comma-joined `String` (`usersByIds()` helper). Lists use identity equality in Dart — a fresh `List<String>` per `build()` was creating a new family cache key every frame, refiring `getUser` calls and resetting `AsyncValue` to loading. Manifested as "Unknown member" labels that never resolved. All five call sites migrated.
- `getUser` now reads `email` from the public users doc too (fallback for the private-subdoc path when permission-denied). Diagnostic `developer.log` lines added on the failure paths.
- All call sites prefer `displayName` → `email` → "Unknown member" (last-resort label).

**SettingsRow API + dark-mode tests**
- `SettingsRow` got an optional `trailing: Widget?` slot (replaces the default chevron when provided) — the Theme row needed it.
- Sentinel-color tests assert leading icon + title use `colorScheme.onSurface` and subtitle + chevron use `colorScheme.onSurfaceVariant`.

**Developer experience**
- `.vscode/launch.json` with seven configs (dev / stg / prod × debug / profile / release + web — chrome + `flutter test`).
- `.vscode/settings.json` hides build outputs and routes DevTools externally.
- `main.dart` now passes `flavor: AppFlavor.current` to `FirebaseService.initialize` (was hardcoded to dev via the default param).

**Final audit (Phase 5)**
- Migrated five remaining genuine leaks: `app_dropdown` fillColor + border, `segmented_filter_bar` border, `skeletons.SkeletonBox` placeholder fill, `progress_ring` track color (threaded through `_RingPainter` constructor — `CustomPainter` has no `BuildContext`), `settle_up_fallback_sheet` button foreground colors.
- Brand surfaces deliberately kept: status / priority pill colors, Create Event button (charcoal in both themes), SettleUp sage Copy icons.

## Tests
- **658 passed, 4 skipped** (was 649 before this PR — +9 new across `theme_mode_provider_test`, `theme_switcher_sheet_test`, `theme_switcher_robot`, `social_auth_buttons_svg_test`, `empty_state_placeholder_test`, `settings_row_test`, and the migrated icon / emoji tests).
- `flutter analyze` is clean apart from one pre-existing `TableMigration` experimental-member-use warning in `app_database.dart` (untouched here).

## Manual verification
- iOS Simulator (iPhone 16e): user has verified theme switcher persistence, sign-in brand SVGs, dark-mode readability across Dashboard / Tasks / Chat / Budget / Profile / Edit Profile, empty-state icons, and the name-resolution fix that closed out the "Unknown member" bug.
- Deferred to a follow-up: web screenshot sweep (12 routes × light + dark × 390/768/1280). No programmatic capture path; nothing has surfaced a web-specific regression yet.

## Out of scope
- Web Lottie animation rendering (the fallback-icon path covers any failure).
- `AppColors` token redefinition.
- Onboarding screens / dashboard hero gradients (intentionally brand-fixed).
- ARB / `flutter_localizations` migration.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
