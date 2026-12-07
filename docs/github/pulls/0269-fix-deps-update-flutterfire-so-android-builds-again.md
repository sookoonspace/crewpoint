# Pull request #269: fix(deps): update FlutterFire so Android builds again

- **State:** merged
- **Opened:** 2026-11-25 by sookoonspace
- **Closed:** 2026-11-25
- **Merged:** 2026-11-25
- **Branch:** `fix/flutterfire-android`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/269

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

FlutterFire packages updated within their current major versions, with caret floors at the resolved versions:

| Package | Was | Now |
|---|---|---|
| firebase_auth | 6.5.7 | 6.7.1 |
| cloud_firestore | 6.8.0 | 6.10.2 |
| cloud_functions | 6.3.6 | 6.5.1 |
| firebase_messaging | 16.5.0 | 16.7.1 |
| firebase_storage | 13.4.6 | 13.6.1 |
| fake_cloud_firestore (dev) | 4.2.0 | 4.4.0 |

`firebase_core` (4.15.2) and `firebase_app_check` (0.4.9) are unchanged.

## Why

Since #262 raised `firebase_core` to 4.15.2, every Android build failed: `firebase_auth` 6.5.7's `FlutterFirebaseAuthPlugin.java` reads `FlutterFirebaseCorePlugin.customAuthDomain`, which 4.15.2 moved. CI builds only web, so it went unnoticed until the #241 device checks.

## Checked

- `flutter build apk --flavor dev --debug`: builds (failed before).
- `flutter build ios --flavor dev --simulator --debug`: builds.
- `flutter analyze` and `dart run custom_lint`: no issues.
- `flutter test`: 1,813 passed. One run had a single failure that didn't recur in two further full runs.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
