# Issue #19: Wave 3a: Firebase suite + test fakes + native platform minimums

- **State:** closed
- **Opened:** 2026-08-09 by sookoonspace
- **Closed:** 2026-08-17
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/19

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #16

## What to build

Wave 3a: upgrade the six version-locked Firebase packages plus the two test fakes that mirror them, and raise the native platform minimums this forces. Land as the first of Wave 3's two commits on `chore/dependency-refresh`.

Packages, all in one commit per requirement 7: `firebase_core` 3→4, `cloud_firestore` 5→6, `firebase_auth` 5→6, `firebase_messaging` 15→16, `firebase_storage` 12→13, `cloud_functions` 5→6, `fake_cloud_firestore` 3→4, `firebase_auth_mocks` 0.14→0.15.

The Wave 3 gate is **not** run by this Work Item. It runs once after Wave 3b lands. This Work Item verifies at build level only.

## Required context

- Requirement 28 is the highest-risk item here and no test will catch it. `Settings(persistenceEnabled: true)` currently maps onto the modern JS `persistentLocalCache(...)` at `cloud_firestore_web-4.4.12/lib/cloud_firestore_web.dart:145-153`, not the deprecated `enableIndexedDbPersistence()`. The contract test at `test/app/core/services/firebase_settings_test.dart` asserts the Dart-side constant, not the plugin's internal mapping — so a regression to a memory cache under `cloud_firestore` 6.x would reopen V1 launch blocker #6 with a fully green suite. Inspect the 6.x web plugin source directly.
- iOS deployment target is `13.0` in five places in `ios/Runner.xcodeproj/project.pbxproj`, and `ios/Podfile` line 2 has `# platform :ios, '13.0'` commented out. The per-flavor `ios/{dev,stg,prod}.xcconfig` files carry no deployment target and need no edit.
- Android `minSdk` delegates to `flutter.minSdkVersion` in `android/app/build.gradle.kts:27`. Confirm the delegated value satisfies the Firebase 4.x floor before pinning anything explicitly.
- `lib/firebase_options_{dev,stg,prod}.dart` are `flutterfire configure` output and must never be hand-edited. Three separate Firebase projects: `crewpoint-dev`, `crewpoint-stg`, `crewpoint-prod`. Procedure is in `docs/flutterfire-reconfigure.md`.
- Firebase code sits behind seams that must survive: `IAuthService` (`lib/app/features/auth/data/firebase_auth_service.dart`), `IFcmGateway`, `IChatService`, `IUserRepository`, `IFileExporter`. Tests override these; keeping the interfaces intact is what keeps the suite platform-channel-free and the CI guardrail satisfiable.
- Auth uses `signInWithProvider` on mobile and `signInWithPopup` on web (`firebase_auth_service.dart:81-103`) — `google_sign_in` and `sign_in_with_apple` were deliberately removed in favour of driving OAuth through `firebase_auth` directly. See `ai_specs/auth-google-mobile-fix-plan.md`.
- `fake_cloud_firestore` and `firebase_auth_mocks` are used across `test/harness/`, `test/journeys/`, and repository tests. A fake whose major does not match the real SDK is the most likely source of breakage in this wave.
- Repositories fork on `kIsWeb` to raw Firestore streams (`EventRepository.watchEventsForUser`, `TaskRepository.watchTasksByEventId`, `ChatRepository.watchMessages`, `ExpenseRepository.watchExpensesByEventId`). Those forks must still compile and behave under `cloud_firestore` 6.

## Acceptance criteria

- [x] All eight packages are at the target majors in `pubspec.yaml`, in a single commit, with `pubspec.lock` committed.
- [x] The `Settings(persistenceEnabled: true)` → `persistentLocalCache` mapping is re-confirmed by reading the `cloud_firestore_web` 5.x source, and the file and line evidence is recorded in the commit message. If the mapping changed, the fix lands in this commit and `docs/v1-progress-audit.md` is updated.
- [x] The exact FlutterFire 4.x iOS floor is determined empirically and recorded. If it is 15.0, all five `IPHONEOS_DEPLOYMENT_TARGET` occurrences are set to 15.0 and `ios/Podfile` line 2 is uncommented at `platform :ios, '15.0'`. If it is above 15.0, work stops and is reported rather than raising further — 16.0 drops iPhone 6s, 7, and the original SE and was explicitly declined.
- [x] `pod install` succeeds and `ios/Podfile.lock` is committed.
- [x] The Android `minSdk` resolved from `flutter.minSdkVersion` is confirmed to satisfy the Firebase 4.x floor, with the value recorded in the commit message. Pinned explicitly only if too low.
- [x] `lib/firebase_options_{dev,stg,prod}.dart` are regenerated via `flutterfire configure` if FlutterFire 4.x requires it, and all three compile. Not hand-edited under any circumstance.
- [x] Whether Apple sign-in is configured for the Android client is determined and recorded in the commit message, per requirement 11. If unconfigured, Android's full smoke covers Google only and that limitation is stated — not treated as an upgrade regression.
- [x] All seam interfaces (`IAuthService`, `IFcmGateway`, `IChatService`, `IUserRepository`, `IFileExporter`) are intact, or any forced signature change is applied to both the interface and its test fake in the same commit.
- [x] `grep -rn "Firebase.initializeApp\|FirebaseService.initialize" test/` returns nothing.
- [x] `flutter analyze` reports `No issues found!` and exits 0. (Baseline corrected to **0 issues** by #22 / PR #23 — see Spec #16 requirement 4. It was recorded as 12 against a working tree carrying an uncommitted `pub upgrade` drift.)
- [x] `flutter test` is green with no net loss of coverage. Any test removed or newly skipped is named in the commit message with a one-line justification.
- [x] Build-level verification only: `flutter build ios --no-codesign`, `flutter build apk`, and `flutter build web --release --dart-define=FLAVOR=dev` all succeed. The three-platform full smoke is deferred to Wave 3b.
- [x] Landed as exactly one commit on `chore/dependency-refresh`.

## Covers

- User Stories: 1, 2, 3
- Requirements: 1, 2, 3, 6, 7, 11, 19, 20, 21, 24, 28
- Testing Strategy: 1, 3, 5
- Interview Ledger: L1, L2, L5

## Blocking decisions

- If FlutterFire 4.x requires an iOS deployment floor above 15.0, requirement 20 mandates stop-and-report. Raising to 16.0 is a product decision that was explicitly declined during the interview and cannot be made inside this Work Item.

## Blocked by

#18




---

## Completion

Merged to `main` as [`30432b8`](https://github.com/sookoonspace/crewpoint/commit/30432b8301532485fd84e351680a574ac623b2c2) via PR #32, CI green.

| Check | Result |
| --- | --- |
| `flutter analyze` | `No issues found!` |
| `dart run custom_lint` | `No issues found!` |
| `flutter test` | 859 passing, 4 skipped (up from 849 — 10 flavor tests added) |
| Firebase-init guardrail | clean |
| Builds | web release, Android APK, iOS dev + stg |
| Platform launch | dev, stg, prod all render on iOS, Android, Web |

### Key determinations

- **Requirement 28** — `persistenceEnabled: true` still maps to `persistentLocalCache` (`cloud_firestore_web-5.7.2:154-181`), verified by reading the plugin since no test can catch it. Blocker #6 stays closed.
- **Requirements 19/20** — iOS floor is exactly **15.0**; stop-and-report did not trigger. `platform :ios` uncommented.
- **Requirement 21** — Android floor 23, Flutter delegates 24. No pin.
- **Requirement 11** — Apple-on-Android unconfigured; Android is Google-only.
- **One API break** — `fetchSignInMethodsForEmail` removed from `firebase_auth` 6. `AuthFailure.suggestedProvider` is now always null.

### Landed alongside

Swift Package Manager migration (firebase-ios-sdk 12.17.0 under both managers — no drift; iOS build 59.9MB → 46.0MB), a repair to `stg.xcscheme` which had been building the test bundle since `ca2baf6`, and native-derived flavor resolution so `flutter run --flavor stg` works without a matching define.

### Deferred

Requirement 10's formal full smoke — create a task, both writes confirmed in Firestore, Apple + Google on iOS/Web, web cold-start from IndexedDB cache — was **not** completed item-by-item. All three platforms were confirmed to launch, navigate, sign in and send a chat message across all three flavors, and the founder accepted the wave on that basis. Recorded here so the gate's actual coverage is not overstated.

## Comments

### sookoonspace on 2026-08-17

Completed in PR #32, merged as `30432b8`. See the Completion section in the issue body for verification results and the deferred full-smoke note.
