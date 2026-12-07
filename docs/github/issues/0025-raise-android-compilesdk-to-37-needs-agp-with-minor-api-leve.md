# Issue #25: Raise Android compileSdk to 37 (needs AGP with minor-API-level support)

- **State:** open
- **Opened:** 2026-08-10 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/25

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

**Evaluation + upgrade item, not a Work Item.** No parent Spec. Deliberately kept out of Spec #16's dependency refresh — this is an Android build-toolchain upgrade, not a package bump, and folding it into a wave would destroy the per-wave attribution that Spec's design exists to provide.

## Problem

`flutter_secure_storage` 11.0.0 raises `compileSdk` to 37. The Android build cannot reach that today:

- AGP **8.11.1** requests the legacy target hash `android-37`.
- Google no longer publishes it. `sdkmanager --list` offers only minor-API-level platforms: `platforms;android-37.0`, `37.1`, `37.2-beta1`, `37.2-beta2`.
- The Flutter tool auto-installs `android-37.0` and Gradle still fails: `Failed to find target with hash string 'android-37' in: ~/Library/Android/sdk`.

No SDK install resolves this. It needs an AGP that understands Android's minor API level scheme.

Wave 1 (#17) therefore held `flutter_secure_storage` at `^10.3.1`, which still ships `flutter_secure_storage_darwin` — the discontinued `flutter_secure_storage_macos` implementation was the Spec's stated reason for the bump, so nothing was lost. Version 11's other change, `minSdk` 24, is already Flutter's default and would have been a no-op.

## Current toolchain

| | Version |
| --- | --- |
| AGP | 8.11.1 (`android/settings.gradle.kts`) |
| Gradle | 8.14 (`gradle-wrapper.properties`) |
| Kotlin | 2.2.20 |
| compileSdk | `flutter.compileSdkVersion` = **36** |
| minSdk | `flutter.minSdkVersion` = **24** |
| targetSdk | `flutter.targetSdkVersion` |

`android/app/build.gradle.kts` delegates all three SDK values to the Flutter extension rather than pinning them.

## What this likely costs

AGP **9.3.0** (July 2026) documents "Maximum API level supported: API level 37" and requires **Gradle 9.5.0 minimum**. So the path is plausibly AGP 8.11.1 → 9.x *and* Gradle 8.14 → 9.5+, which is a major jump on both, likely dragging Kotlin and the Flutter Gradle plugin integration with it.

**Not yet verified:** the exact AGP version that first added minor-API-level support. AGP 9.3.0's release notes do not mention `compileSdkMinor` or minor API levels at all — they only state the maximum supported API level. Confirm the real floor from the AGP release notes before planning, rather than assuming 9.3.0 is the minimum.

## Scope when picked up

- [ ] Identify the lowest AGP version that resolves `android-37.0`, and its required Gradle version.
- [ ] Upgrade AGP, Gradle wrapper, and Kotlin as needed.
- [ ] Set `compileSdk = 37` (plus `compileSdkMinor` if that is the mechanism) in `android/app/build.gradle.kts`, overriding `flutter.compileSdkVersion`.
- [ ] Raise `flutter_secure_storage` to `^11.x` and confirm `minSdk` 24 is still satisfied.
- [ ] Verify no device-support regression — `compileSdk` is backward compatible and does not drop devices, but confirm `minSdk` / `targetSdk` are untouched.
- [ ] Full gate: `flutter analyze` (0 issues), `dart run custom_lint`, `flutter test` (849 pass / 4 skip), and a boot smoke on **all three** platforms — an AGP change can break the iOS and web builds indirectly through the Flutter tool.

## Sequencing

Not urgent. `flutter_secure_storage` 11.0.0 is roughly a week old and 10.3.1 is fully functional. Best done **after** Spec #16's four waves complete, so it is not competing with the Firebase suite upgrade (Wave 3) for the same Android build surface — Wave 3 already has its own Android minimum work in requirement 21.

## Related

- #17 Wave 1 — where the block surfaced; commit records the hold
- #16 Spec requirement 21 — Android `minSdk` confirmation, Wave 3
