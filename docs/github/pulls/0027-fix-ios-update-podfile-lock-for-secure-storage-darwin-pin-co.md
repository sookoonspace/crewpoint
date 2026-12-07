# Pull request #27: fix(ios): update Podfile.lock for secure_storage_darwin + pin CocoaPods for the refresh

- **State:** merged
- **Opened:** 2026-08-10 by sookoonspace
- **Closed:** 2026-08-10
- **Merged:** 2026-08-10
- **Branch:** `fix/ios-podfile-and-cocoapods-pin`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/27

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Two iOS follow-ups to Wave 1 (#26). Neither changes a Dart dependency.

## 1. `Podfile.lock` was left stale by #26 — `4ed5fc4`

Wave 1 moved `flutter_secure_storage` 9.2.4 → 10.3.1, which swaps the iOS implementation package from `flutter_secure_storage` to `flutter_secure_storage_darwin`. The pod name changes with it.

`main` currently names a pod that `pubspec.yaml` no longer resolves:

```
main:  - flutter_secure_storage (6.0.0)
here:  - flutter_secure_storage_darwin (10.0.0)
```

It slipped through because no CocoaPods install ran between the upgrade and the merge. The Wave 1 iOS boot smoke *did* build and run the app — but that build silently migrated the project to SPM and deleted the pods instead of updating them, so a correct CocoaPods lock was never generated.

## 2. Pinning CocoaPods for the refresh — `782efd6`

Flutter 3.44 stable ships Swift Package Manager with `enabledByDefault: true` (`flutter_tools/lib/src/features.dart`). An ordinary `flutter run -d ios` therefore migrates the project off CocoaPods with no opt-in:

- `ios/Podfile.lock` 1608 lines → **22** (only `Flutter` and `printing` remain)
- `project.pbxproj` gains `FlutterGeneratedPluginSwiftPackage`, loses the `[CP] Copy Pods Resources` phase
- `dev.xcscheme` gains a `PreActions` shell step
- `swiftpm/Package.resolved` appears in both the xcodeproj and the xcworkspace — **16 pins** covering Firebase, abseil, app-check

This happened unprompted during the Wave 1 smoke and has been reverted here.

**The migration itself is fine** — the iOS smoke passed with it active. The *timing* is the problem. Wave 3 (#19) upgrades the entire Firebase suite and raises the iOS deployment target through `ios/Podfile` per Spec #16 requirements 19–20. Changing the iOS dependency manager during that wave would make any iOS failure unattributable between Firebase and SPM — exactly the ambiguity the four-wave structure exists to prevent.

### Why `pubspec.yaml` and not `flutter config`

`flutter config --no-enable-swift-package-manager` is global and would affect every Flutter project on the machine. The project-level `flutter: config:` block outranks both the global value and the `FLUTTER_SWIFT_PACKAGE_MANAGER` env var, and it travels with the repo so CI and any other contributor get the same behaviour.

**Verified:** `flutter build ios --config-only` with no environment override leaves `project.pbxproj`, `dev.xcscheme` and the swiftpm directories untouched, and runs `pod install` as before.

Adopting SPM deliberately after the refresh is worth doing on its own terms — remove the block then.

## Checks

| Check | Result |
| --- | --- |
| `flutter analyze` | `No issues found!` |
| `flutter test` | 849 passing, 4 skipped |

*(An earlier local analyze reported 6636 issues — all inside `build/ios/SourcePackages/`, third-party source checked out by SPM during the migration build. Gitignored debris, cleared; it never reaches CI, which builds from a fresh checkout.)*

🤖 Generated with [Claude Code](https://claude.com/claude-code)

https://claude.ai/code/session_01M8VjrSCpnZYbpYLAF8X24g
