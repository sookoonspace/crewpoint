# Pull request #168: feat(app): report crashes to Sentry with no personal data

- **State:** merged
- **Opened:** 2026-11-12 by sookoonspace
- **Closed:** 2026-11-12
- **Merged:** 2026-11-12
- **Branch:** `feat/crash-reporting`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/168

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Work item #92 (it stays open until a real test crash from dev is confirmed in Sentry).

## What
- `ICrashReporter` seam (`crash_reporter.dart`) and `crashReporterProvider`, which sends nothing unless `main` overrides it, so tests never reach Sentry.
- `SentryCrashReporter.start` runs in `main` once the flavor is known, but only when `SENTRY_DSN` is set. The environment is the flavor.
- No personal data in reports (decided in Spec #44, OQ 4):
  - `sendDefaultPii` is off; no screenshots, view hierarchy or printed-log breadcrumbs.
  - `scrubEvent` drops the user, request, server name, device name and extra data, masks emails, phone numbers and long IDs in error text and breadcrumbs, and replaces IDs in routes.
- Debug builds report only with `SENTRY_DEBUG=true`.
- Dev Tools has a "Crash reporting" card: send a test report, or throw an uncaught test error.
- `docs/ops/backups-and-alerts.md` covers Sentry setup, including the server-side scrubbing settings for native crashes.

## Dependencies
- `sentry_flutter` 9.30.1, not 10.x: 10 needs Android 8.0 (API 26), and the app supports Android 7.0 (API 24). The owner chose to keep Android 7.
- Sentry 9 needs `jni` 0.14, so the indirect `path_provider_android` moves from 2.3.1 to 2.2.23.
- iOS adds `sentry-cocoa` 8.58.4.

## Tests
- Unit tests for scrubbing and options; a widget test for the Dev Tools card.
- `O-02` acceptance tests for the crash-reporting part. O-02 is now PARTIAL and stays off the finished list until #93 adds backend alerts.
- All 1,573 Flutter tests pass; `flutter analyze` and `custom_lint` are clean.
- Builds succeed for web release, Android dev debug, and iOS dev (no codesign).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
