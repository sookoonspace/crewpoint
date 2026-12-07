# Pull request #28: chore(deps): Wave 2 — go_router 14.8.1 → 17.5.0

- **State:** merged
- **Opened:** 2026-08-13 by sookoonspace
- **Closed:** 2026-08-14
- **Merged:** 2026-08-14
- **Branch:** `chore/dependency-refresh`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/28

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Wave 2 of the dependency refresh. Implements #18 (Spec #16).

The wave itself is one commit touching only `pubspec.*`. Everything else here is fallout from a **Flutter SDK upgrade forced mid-review**, kept in separate commits so `git revert e16493f` stays surgical.

## The wave — `e16493f`

`go_router` **14.8.1 → 17.5.0**, three major versions, **zero source changes**. `app_router.dart` and `main.dart` are byte-identical to Wave 1. The Work Item named 17.4.0; 17.5.0 is what resolves, per the exact-version pubspec convention.

Each breaking change was checked against the code, not assumed harmless:

- **15.0.0 — URLs now case sensitive.** No-op: every `AppRoutes` constant and inline path segment is already lowercase, and no call site passes a mixed-case location. `:taskId` / `:eventId` are parameter names, not matched text.
- **16.0.0 — `GoRouteData` changes.** Does not apply — no `GoRouteData`, `TypedGoRoute`, or `go_router_builder` anywhere.
- **17.0.0 — `ShellRoute` notifies observers by default.** Does not reach this project: no `NavigatorObserver` is registered, and `onRouteChanged` fires from inside `redirect` (`app_router.dart:88`), not an observer.

Both patterns the Work Item flagged survive: the router is still built **exactly once** with `refreshListenable`, and `onRouteChanged` still defers its `currentRouteProvider` write onto a microtask — `redirect` timing is unchanged, so that guard is still necessary.

## Why the other four commits exist

CI runs `subosito/flutter-action` with `channel: stable` and **no version pin**, so it moved to Flutter 3.47.0 mid-review while local was on 3.44.8. That failed a gate Wave 2 did not break — `main` failed identically. Local was upgraded to 3.47.0 to match, which surfaced the rest.

**`323a2ae` — three warnings from the 3.47 analyzer.** Two are genuine error-handling holes, not style: `expense_repository.dart:163` and `task_repository.dart:330` each did `return _hydrate...(rows);` inside a `try`. Returning the future without awaiting lets it escape the block, so a rejection **bypassed the catch entirely** instead of degrading to an empty list. Both now `return await` — a behaviour change, and the one the surrounding code always intended. The third (`errorBlob` "never given a value") is an analyzer false positive: the redirecting constructor `_FcmDiagnosticResult.failure` supplies it, is called from the catch at line 122, and the value is read at line 213. Suppressed narrowly with the reasoning inline rather than restructuring correct code.

**`2259c99` — analysis_options migration.** Flutter 3.47 rewrites `analysis_options.yaml` on every `analyze` run ("Upgrading analysis_options.yaml to exclude build and platform directories"), so leaving it uncommitted means a permanently dirty tree. Incidentally prevents the class of noise that produced 6636 spurious issues earlier in this refresh, when an iOS build left SPM checkouts under `build/ios/SourcePackages`.

**`88c1cbc` — a real test flake, fixed properly.** `global_inbox_provider_test.dart` failed on CI at 848/1 while passing 849 locally. `_readAfterPump` waited two fixed 10ms delays then read, betting the graph settles in 20ms. The provider fans out across a family of per-event message streams, so the microtask count scales with how many events a test seeds — a fixed delay can never be correct, only lucky. Replaced with a bounded poll (read until not `AsyncLoading`, 5s deadline): deterministic anywhere, still fails on a genuine hang, and faster since settled tests return immediately. Three tests deliberately assert *still loading* (seeded with `Stream.empty()` or a never-completing `Completer`) and keep the fixed wait via `expectSettled: false`. No assertion weakened, no test removed or skipped.

## ⚠️ `2513809` — iOS deployment target 13.0 → 15.0

**A user-visible product change, not tool churn.** Building on Flutter 3.47 automatically rewrote all 12 `IPHONEOS_DEPLOYMENT_TARGET` occurrences and the `ios/Podfile` line. Devices that can run only iOS 13 or 14 can no longer install the app.

It is the target Spec #16 already accepted — requirement 19 plans exactly 15.0, and requirement 20 records that 16.0 was explicitly declined for dropping the iPhone 6s, 7 and original SE. iOS 15 supports the same device set as iOS 13 (6s and later), so practical fallout is limited to users who never updated.

But it arrives from an unexpected direction: requirement 19 assigns this to **Wave 3**, driven by the Firebase upgrade, not to an SDK bump during Wave 2. Committed separately so a Wave 2 revert cannot silently drop the minimum back to 13.0.

**Requirement 19 remains half-done** — it also wants `platform :ios` *uncommented*. Flutter updated the version inside the comment but left it commented, and uncommenting changes pod resolution, so that stays Wave 3's deliberate step.

The CocoaPods pin from #27 **held**: no `FlutterGeneratedPluginSwiftPackage`, no swiftpm directories, `pod install` ran normally. Flutter 3.47 did not re-attempt the SPM migration.

## Gate

| Check | Result |
| --- | --- |
| `flutter analyze` | `No issues found!` — exit 0 |
| `dart run custom_lint` | `No issues found!` |
| `flutter test` | **849 passing, 4 skipped** — none added, removed, or skipped |
| 14 journey tests | pass **unmodified** |
| Router tests | pass — unmatched-route `errorBuilder` + all six resolve-by-ID sub-routes |
| Boot smoke 9a & 9b — iOS / Android / Web | **pass**, re-run on Flutter 3.47.0 |
| CI | `flutter` ✅ · `web-build` ✅ · `update_release_draft` ✅ |

## Smoke log triage

Nothing below is caused by this wave; recorded so it isn't re-investigated.

- **Environmental:** Play-services artifacts on the emulator (`GoogleApiManager` `SecurityException`, Phenotype `DEVELOPER_ERROR`, `ProviderInstaller`), startup jank, and a web console consisting entirely of browser extensions.
- **Intentional:** `PERMISSION_DENIED` on `users/{otherUid}/private/profile` — `FirestoreUserRepository.getUser()` deliberately attempts the private read and catches `permission-denied` to fall back to the public projection. The rules are working.
- **New, tracked for Wave 3:** `Plugin FLTFirebaseAuthPlugin uses deprecated application lifecycle events... request UIScene lifecycle support.` Wave 3 upgrades exactly that plugin.
- **Pre-existing, filed as #29:** PDF exports drop curly apostrophes and other non-Latin-1 characters.

## Follow-up worth its own decision

CI's Flutter remains **unpinned**, so its toolchain can change under any future wave for reasons unrelated to that wave — exactly what happened here. Worth pinning before Wave 3.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

https://claude.ai/code/session_01M8VjrSCpnZYbpYLAF8X24g
