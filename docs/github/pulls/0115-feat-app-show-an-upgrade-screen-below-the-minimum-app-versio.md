# Pull request #115: feat(app): show an upgrade screen below the minimum app version

- **State:** merged
- **Opened:** 2026-11-06 by sookoonspace
- **Closed:** 2026-11-06
- **Merged:** 2026-11-06
- **Branch:** `feat/minimum-app-version`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/115

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #64 (Stage 1.4, Req 34a).

## What
- **`config/app`**: a public document with `minVersion`, and optionally `storeUrls.ios` and `storeUrls.android`. Rules allow anyone to read it and no client to write it. It's changed from the console or the Admin SDK.
- **Startup check**: `AppVersionCheck` reads the config through `IAppConfigSource` and the app's version through `IAppInfo`, which wraps `package_info_plus`. It compares `major.minor.patch`, ignores the build number, and treats a version it can't read as passing.
- **`AppUpdateGate`**: sits in `MaterialApp.router`'s `builder`, so the router is never rebuilt. Below the minimum, it shows a full-screen message:
  - Android: a store link, falling back to the Play Store page for the package.
  - iOS: the configured link only, because an App Store URL needs an app ID we don't have yet. Without one, the screen tells people to update from their app store.
  - Web: a Reload button, behind a new `IPageReloader` seam.
- **Read failures**: if the document can't be read within 5 seconds, the app carries on. The app also shows as normal while the check runs.

## Tests
- Rules: public read, signed out too; no client write; other `config/*` documents stay private. Written first.
- Version comparison and the check: written one behaviour at a time, red then green.
- Widget tests: below the minimum, at the minimum and a failed read, on Android, iOS, web and other; plus store links, the iOS case with no link, and web reload.
- `flutter analyze` and `custom_lint` clean. `flutter test`: 1,072 passed, 4 skipped. `npm test`: 489 passed.

## Notes
- The Firestore adapter and the gate widget were written alongside their tests rather than strictly test first.
- No `config/app` exists on any project yet, so nothing changes until one is created. Raising the minimum is a step in the #66 rollout.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
