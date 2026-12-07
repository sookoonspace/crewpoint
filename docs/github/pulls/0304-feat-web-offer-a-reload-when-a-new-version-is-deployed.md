# Pull request #304: feat(web): offer a reload when a new version is deployed

- **State:** merged
- **Opened:** 2026-12-02 by sookoonspace
- **Closed:** 2026-12-02
- **Merged:** 2026-12-02
- **Branch:** `feat/web-new-version-banner`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/304

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Found on dev: a tab left open kept running an old build after deploys, so new features didn't show until a new window was opened.

- **Build ID:** `scripts/build_web.sh` compiles `BUILD_ID` (commit and time) into the app and writes the same ID to `build/web/build.json`.
- **Check:** `newVersionProvider` asks `ILatestBuildSource` (`/build.json`, fetched with `no-store`) every 10 minutes and when the tab comes back to the foreground. Builds without an ID (native, debug, tests) never ask; failures are logged and asked again next time.
- **Banner:** `NewVersionBanner`, in the router's builder inside `AppUpdateGate`, shows "A new version of CrewPoint is ready." with **Reload** (`IPageReloader`) and **Later** (hidden until the page loads again). English and Gujarati.
- **Caching (firebase.json, all three sites):** `.js`, `.mjs` and `.wasm` were `public, max-age=31536000, immutable`, but `main.dart.js` and `flutter_bootstrap.js` keep their names across builds, so a normal reload could keep the old app. They are now `no-cache` (revalidated each load, a 304 when unchanged), and `/build.json` is `no-store`. Each load makes a few more small requests.

Tests: six widget tests (newer build, same build, back to the tab, Later, a failed check, no ID; 320 px at 200% text, dark, Gujarati). All 1,982 tests pass; analyze and custom_lint are clean; a dev web build writes `build.json` with the ID compiled into `main.dart.js`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
