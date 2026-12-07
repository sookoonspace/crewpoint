# Pull request #23: fix(web): enable Firestore offline persistence + establish clean baseline

- **State:** merged
- **Opened:** 2026-08-09 by sookoonspace
- **Closed:** 2026-08-10
- **Merged:** 2026-08-10
- **Branch:** `fix/web-firestore-persistence`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/23

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Implements #22 (parent Spec #16).

Lands the finished web-Firestore-persistence fix plus accumulated tooling churn, and establishes the verified clean baseline the four dependency-refresh waves will be measured against. **No `pubspec.yaml` dependency version changes.**

## What's in here

**The fix.** `FirebaseService.firestoreSettings` declares `Settings(persistenceEnabled: true)`; `initialize()` assigns it to `FirebaseFirestore.instance.settings` immediately after `Firebase.initializeApp`, before any provider touches Firestore. On web the plugin maps this onto the modern JS `persistentLocalCache(...)`, so reads hydrate from IndexedDB on cold start. `cacheSizeBytes` stays unset (40 MB LRU default) to keep a ceiling on IndexedDB growth. Persistence is single-tab — the plugin exposes no tab manager; secondary tabs run uncached and stay functional online.

**Its test.** `test/app/core/services/firebase_settings_test.dart` locks the configuration contract. The real IndexedDB behaviour is only observable in a browser, so the test asserts the settings rather than the effect.

**Docs.** `docs/v1-progress-audit.md` marks V1 launch blocker #6 resolved in three places. `docs/guide/README.md` rewrites tester constraints 2 and 3 — cached reads now work, but the UI still offers no offline-write affordance.

**Absorbed benign churn.** `ios/Podfile.lock` (GoogleUtilities 8.1.0 → 8.1.1 from a stray `pod install`), `ios/Runner.xcodeproj/project.pbxproj` (Xcode 26.3 re-quoting `AppIcon-dev` / `AppIcon-stg` across six build configs), plus previously untracked `CLAUDE.md`, `.act/`, `devtools_options.yaml`, `docs/gcp_budget_settings.md`, and `docs/ui_screenshots/`.

## Two decisions worth reviewing

**`pubspec.lock` drift reverted.** The working tree carried a 46-package `pub upgrade` drift (`pdf` 3.12→3.13, `build_runner` 2.13→2.15, `lottie` 3.3→3.5, `xml` 6.6→7.0, …). That is Wave 1's work and belongs in Wave 1's individually revertible commit, not here — Spec requirement 2 depends on that granularity. What remains is the 4-package delta the current Flutter SDK forces on `flutter pub get`: `meta` 1.17.0→1.18.0, `test` 1.30.0→1.31.0, `test_api` 0.7.10→0.7.11, `test_core` 0.6.16→0.6.17.

**Analyze baseline corrected from 12 issues to 1.** The recorded 12-issue baseline was measured on the drifted tree. The 11 `prefer_const_constructors` infos in `expense_pdf_builder.dart` / `task_pdf_builder.dart` are caused by `pdf` 3.13.0 making those constructors const-capable — on `pdf` 3.12.0 they do not fire. Verified empirically by analyzing both locks. Spec #16 requirement 4 is updated to match. **Consequence for Wave 1:** taking `pdf` 3.13.0 will reintroduce those 11 infos, and Wave 1 must const-fix them under its own gate rather than inheriting them as pre-existing.

## Verification

Run on a clean tree — `flutter clean`, `rm -rf build/unit_test_assets`, `flutter pub get`, `dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `flutter analyze` | 1 issue — `experimental_member_use` warning for Drift's `TableMigration` at `lib/app/core/database/app_database.dart:172` |
| `flutter test` | **849 passing, 4 skipped** (matches the recorded count) |
| `grep -rn "Firebase.initializeApp\|FirebaseService.initialize" test/` | no matches |
| `pubspec.yaml` dependency versions | unchanged |

Platform smoke runs are not part of this Work Item — the Spec gates those per wave, starting at Wave 1.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

https://claude.ai/code/session_01M8VjrSCpnZYbpYLAF8X24g
