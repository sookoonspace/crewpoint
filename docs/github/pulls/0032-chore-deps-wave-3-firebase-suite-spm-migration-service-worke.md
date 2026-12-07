# Pull request #32: chore(deps): Wave 3 — Firebase suite + SPM migration + service worker

- **State:** merged
- **Opened:** 2026-08-15 by sookoonspace
- **Closed:** 2026-08-17
- **Merged:** 2026-08-17
- **Branch:** `chore/dependency-refresh`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/32

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Wave 3 of the dependency refresh — the Firebase suite — plus the Swift Package Manager migration and one pre-existing iOS defect it exposed. Implements #19 and #20 (Spec #16).

Six commits, each separately revertible:

| Commit | What |
| --- | --- |
| `69cb6c6` | **Wave 3a** — Firebase suite + test fakes + iOS 15.0 floor |
| `56083b3` | `fix(ios)` — repair `stg.xcscheme` (pre-existing defect) |
| `87e9ae9` | `chore(ios)` — migrate iOS to Swift Package Manager |
| `8640aaa` | **Wave 3b** — messaging service worker → Firebase JS 12.17.0 |
| `c63941c` | `feat(dx)` — fail loudly on flavor mismatch + `scripts/run.sh` |
| `10fc36f` | `chore(ios)` — absorb Flutter `customLLDBInitFile` scheme attribute |

## Wave 3a — the Firebase suite

All eight packages in one commit per requirement 7 (the six are version-locked to each other; the fakes must move with them):

| Package | From | To |
| --- | --- | --- |
| `firebase_core` | ^3.13.0 | **^4.13.0** |
| `cloud_firestore` | ^5.6.7 | **^6.8.0** |
| `firebase_auth` | ^5.5.3 | **^6.5.7** |
| `firebase_messaging` | ^15.2.0 | **^16.5.0** |
| `firebase_storage` | ^12.4.4 | **^13.4.6** |
| `cloud_functions` | ^5.3.3 | **^6.3.6** |
| `fake_cloud_firestore` | ^3.0.3 | **^4.2.0** |
| `firebase_auth_mocks` | ^0.14.1 | **^0.15.2** |

### Requirement 28 — web persistence re-confirmed by reading the plugin

No test can catch a regression here: `firebase_settings_test.dart` asserts the Dart-side constant, not the plugin's internal mapping, so a silent fall back to a memory cache would reopen V1 launch blocker #6 with a fully green suite.

`cloud_firestore_web-5.7.2/lib/cloud_firestore_web.dart:154-181` branches on `persistenceEnabled`: null or false takes `memoryLocalCache(null)`, otherwise it builds `PersistentCacheSettings` and calls `persistentLocalCache(cacheSettings)`. **The mapping survives.** Blocker #6 stays closed.

### Requirements 19 and 20 — iOS floor is exactly 15.0

Determined empirically, not assumed. All six plugin podspecs declare `s.ios.deployment_target = '15.0'`, and `firebase_core-4.13.0/ios/firebase_sdk_version.rb` pins Firebase iOS SDK **12.17.0**, whose documented minimum is iOS 15.0 (raised from 13.0 in 12.0.0). **Not above 15.0, so requirement 20's stop-and-report does not trigger.**

`IPHONEOS_DEPLOYMENT_TARGET` was already 15.0 in all twelve places (Flutter 3.47 raised it during Wave 2, #28), so this only completes requirement 19's remaining half: `ios/Podfile` is now uncommented at `platform :ios, '15.0'`.

`ios/Podfile.lock` had to be **regenerated**, not updated — the old lock pinned `Firebase/Storage (= 11.15.0)` against the new plugin's required `12.17.0`, which CocoaPods reports as unresolvable.

### Requirement 21 — Android floor satisfied

Highest declared minSdk across the six plugins is `firebase_auth` at **23**; `build.gradle.kts` delegates to `flutter.minSdkVersion` = **24**. No explicit pin needed.

### The one API break across six majors

`firebase_auth` 6 removed `FirebaseAuth.fetchSignInMethodsForEmail`. The removal is deliberate and has no replacement — the call reveals whether an email is registered, which is what Email Enumeration Protection exists to prevent.

`FirebaseAuthService` now returns `const []`, exactly what the API already returned under enumeration protection, so every caller behaves as it already did in that configuration. **User-visible effect:** `AuthFailure.suggestedProvider` is now always null, so a failed password sign-in on an OAuth-only account shows "Incorrect email or password" instead of routing to the right provider tile (`email_auth_form.dart:65-69`). That affordance is gone regardless of the choice made here.

The seam, its three tests and the UI branch are kept intact so the contract survives if Firebase ships an enumeration-safe replacement.

### Requirement 11 — Apple on Android is not configured

`docs/apple-sign-in-web-setup.md` has zero Android mentions and `AndroidManifest.xml` carries no Apple/OAuth redirect config. The code path supports it, but the Service ID and return URL live in the Firebase console. **Android's full smoke covers Google only** — a documented limitation, not an upgrade regression.

## Swift Package Manager migration

#27 deferred this to avoid making an iOS failure unattributable between Firebase and SPM. That concern is real but is solved by **sequencing, not deferral**: Wave 3a landed and was verified on CocoaPods first, and SPM lands separately on top.

Two facts made waiting the worse option:

- **Firebase is retiring CocoaPods.** `pod install` warns that new versions stop publishing to CocoaPods after **October 2026**, specs repo read-only that December. Existing versions stay installable, but fixes stop arriving.
- The iOS build was already churned by Wave 3a, so this costs one disruption instead of two.

**Version parity verified, not assumed.** Under CocoaPods the Firebase iOS SDK is pinned by `firebase_sdk_version.rb`; under SPM it resolves independently. `Package.resolved` pins **firebase-ios-sdk 12.17.0** — identical — across 14 packages. No silent drift.

`Podfile.lock` collapses 1608 → 22 lines; only `Flutter` and `printing` remain on CocoaPods (`printing` has no SPM support). iOS build size drops **59.9MB → 46.0MB**.

## A pre-existing defect SPM exposed

`stg.xcscheme` had an **empty `<BuildAction>`** and referenced only `RunnerTests` — no `BuildableReference` for `Runner` at all. `flutter build ios --flavor stg` resolved to `space.sookoon.crewpointApp.RunnerTests` and **built the unit-test bundle instead of the app**.

Pre-existing on `main`, dating to `ca2baf6`. SPM parses schemes strictly and refused the flavor outright, which is the only reason it surfaced. Rebuilt from the known-good `prod.xcscheme`, remapping the five `-prod` build configuration names to `-stg`. Now produces `CrewPoint Stg.app` (50.0MB).

## Wave 3b — service worker

`web/firebase-messaging-sw.js` hardcoded the Firebase JS compat SDK at 10.13.2 in both `importScripts`. Nothing regenerates this file, so it drifts silently every time Firebase moves — Wave 3a left a two-major gap.

Bumped to **12.17.0**, chosen because `firebase_core_web-3.10.0/lib/src/firebase_sdk_version.dart:9` declares `supportedFirebaseJsSdkVersion = '12.17.0'` and warns at runtime on mismatch. It is also the version the iOS SDK resolves to under both CocoaPods and SPM — **all three platforms now sit on one Firebase version.** Both compat URLs confirmed HTTP 200 before pinning.

### Requirement 23 — service-worker evidence

Verified by driving Chrome against a release build served locally:

```
scriptURL:  http://127.0.0.1:8088/firebase-messaging-sw.js
state:      activated
pinned:     12.17.0  (both importScripts)
```

Reaching `activated` is the meaningful proof: a worker whose `importScripts` 404'd or whose `firebase.initializeApp` threw would fail during evaluation and never activate.

**But the honest result is more than a green check.** On first load, `navigator.serviceWorker.getRegistrations()` returned **zero registrations** — the worker had to be registered manually to test it. `providers.dart:134` reads the web VAPID key via `String.fromEnvironment('FIREBASE_VAPID_KEY')`, and `.env.dev` contains only commented-out placeholders. Web `getToken()` therefore receives `null`, and the plugin never registers the worker at all.

That is a **pre-existing configuration gap**, not a Wave 3 regression, and it is filed as **#31**. `docs/guide/README.md` constraint 4 has been absorbing it — it describes push *delivery* as deferred, when registration never starts.

## Flavor mismatch produced a blank screen — now it fails loudly

Reported during smoke testing: stg and prod "wouldn't get past the loading screen", iOS was blank, and web appeared to load dev. **None of it was a Wave 3 regression.** All five combinations were re-tested from fresh builds and work — Android stg (signed-in Home screen), Android prod, iOS stg, iOS prod, and Web stg (**221 requests to `crewpoint-stg`, 0 to dev**).

The cause was the invocation. `flutter run --flavor stg` omits `--dart-define=FLAVOR=stg`, and the two are independent: `--flavor` selects the native build, the define selects the Dart-side Firebase project and **defaults to `dev`**. Reproduced and traced:

1. `--flavor stg` packages the stg `google-services.json`.
2. Android's Firebase SDK auto-initializes `[DEFAULT]` from it before Dart runs.
3. `main` calls `initialize(flavor: AppFlavor.current)` — dev, with no define.
4. Re-creating `[DEFAULT]` with different options throws `[core/duplicate-app]`.
5. Unhandled, so `runApp` never executes → blank screen, `Width is zero. 0,0`.

Dev only appeared to work because the fallback matched. `.vscode/launch.json` was already correct for all three flavors, but has no effect on `flutter run` in a terminal.

**`c63941c`** adds two things. `_assertFlavorMatchesNativeBuild()` runs before `Firebase.initializeApp` and compares the native package/bundle id to `AppFlavor.current.appId` — safe to assert on, since there is no `applicationIdSuffix` on Android and the three `ios/*.xcconfig` files pin `PRODUCT_BUNDLE_IDENTIFIER` to exactly those values. And `scripts/run.sh <dev|stg|prod>` is the terminal counterpart to launch.json, forwarding extra args and dropping `--flavor` for web.

Verified on the emulator — before:

```
Unhandled Exception: [core/duplicate-app] A Firebase App named "[DEFAULT]" already exists
```

after:

```
Bad state: Flavor mismatch: the native build is "space.sookoon.crewpoint.stg"
but FLAVOR resolved to "dev" ("space.sookoon.crewpoint.dev").
Pass both flags — they are independent:
  --flavor <flavor> --dart-define=FLAVOR=<flavor>
Or use the wrapper that does it for you: scripts/run.sh <flavor>
```

Not attempted here: removing the footgun outright by having mobile call `Firebase.initializeApp()` with no options, so the native config is the single source of truth. `AppFlavor.current` also drives `legalBaseUrl` and `appId`, which would stay dev-defaulted — a quieter inconsistency in place of a loud crash. It belongs in its own change.

## Verification

| Check | Result |
| --- | --- |
| `flutter analyze` | `No issues found!` — exit 0 |
| `flutter test` | **849 passing, 4 skipped** — none added, removed, or skipped |
| Firebase-init guardrail | `grep` over `test/` returns nothing |
| `flutter build web --release` | ✓, worker carries 12.17.0 |
| `flutter build apk --flavor dev` | ✓ 78.6MB |
| `flutter build ios --no-codesign --flavor dev` | ✓ 46.0MB |
| `flutter build ios --no-codesign --flavor stg` | ✓ 50.0MB |
| Service worker | ✓ activated, 12.17.0 |
| Android stg / prod, iOS stg / prod | ✓ all launch and render (fresh builds) |
| Web stg runtime project | ✓ 221 `crewpoint-stg` requests, 0 dev |

Seams intact — `IAuthService`, `IAuthRepository`, `IUserRepository`, `IChatService`, `IFileExporter` all keep their signatures, so no fake needed changing. `lib/firebase_options_{dev,stg,prod}.dart` are byte-identical; FlutterFire 4.x did not change the generated shape.

## Gate status — not yet complete

Requirement 10's three-platform **full smoke** is outstanding. Partially covered on dev builds already: sign-in, navigation, and a chat message write on all three, with Android confirming the native upgrade landed (`Firestore 26.5.0`, up from 25.1.4).

Still to confirm: **create a task**, **both writes verified in Firestore**, **Apple + Google on iOS and Web**, and the **web cold-start from IndexedDB cache** — the user-visible proof that the persistence fix from PR #23 survived the Firebase major.

A gate failure reverts **both** Wave 3 commits (`8640aaa` and `69cb6c6`), leaving the SPM migration and the stg fix standing on their own.

## Follow-ups filed

- **#31** — web FCM has no VAPID key, so the service worker never registers
- **#29** — PDF exports drop curly apostrophes
- **#25** — Android compileSdk 37 needs an AGP with minor-API-level support

Also noted: `cloud_firestore` 6 adds `webPersistentTabManager`, which **invalidates the Spec's "the plugin exposes no tab manager" premise** — multi-tab web persistence is now possible. Not actioned here; the docs asserting it is impossible are now stale.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

https://claude.ai/code/session_01M8VjrSCpnZYbpYLAF8X24g
