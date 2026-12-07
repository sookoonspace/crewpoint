# Pull request #169: fix(app): keep location and web errors out of crash reports

- **State:** merged
- **Opened:** 2026-11-16 by sookoonspace
- **Closed:** 2026-11-16
- **Merged:** 2026-11-16
- **Branch:** `fix/crash-report-location`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/169

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Work item #92. These are follow-ups from checking real reports in the dev Sentry project (`sookoon-llc/desk`).

## Found and fixed
| Gap | Fix |
|---|---|
| Sentry worked out the sender's **town** from their connection whenever a report had no IP, even with "Prevent Storing of IP Addresses" on | Every report carries the placeholder IP `0.0.0.0`, which leaves nothing to look up; the project discards it on arrival |
| iOS added a per-install ID (`device_app_hash`) | `scrubEvent` removes it |
| **Web:** Sentry's JavaScript SDK reported uncaught errors itself, **unscrubbed** (the test email arrived in the title) | On web, `main` runs inside `runWithCrashReporting`'s zone, so uncaught Dart errors go through `scrubEvent`; `dropUnscrubbedWebReports` makes the JS SDK drop what it catches on its own (the app's reports reach it via `sendEnvelope`, which skips that filter) |

Trade-off: on web, errors raised outside Dart (browser or third-party scripts) are no longer reported.

## Verified against dev Sentry
- **iOS simulator:** handled and uncaught reports arrived with `<email>`, `<phone>` and `<id>` masked, the route as `/dashboard/event/:id/people/:id`, no user, no IP, no location and no device ID.
- **Android emulator:** same result.
- **Web release in Chrome:** the handled report arrived scrubbed. The uncaught error is now `handled=no`, `mechanism=runZonedGuarded`, scrubbed, with no location, and nothing came from the JS SDK.

## Checks
- All 1,574 Flutter tests pass; `flutter analyze` and `custom_lint` are clean.
- Acceptance shows only the 4 known gaps (A-03, J-09, K-03, U-03).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
