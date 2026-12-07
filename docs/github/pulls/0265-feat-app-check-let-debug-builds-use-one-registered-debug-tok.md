# Pull request #265: feat(app-check): let debug builds use one registered debug token

- **State:** merged
- **Opened:** 2026-11-25 by sookoonspace
- **Closed:** 2026-11-25
- **Merged:** 2026-11-25
- **Branch:** `feat/app-check-debug-token`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/265

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

- `Env.appCheckDebugToken` reads `APP_CHECK_DEBUG_TOKEN` from `--dart-define-from-file=.env.<flavor>`.
- `AppCheckStarter` passes it to `AndroidDebugProvider` and `AppleDebugProvider` in debug builds; empty means each device makes its own token, as before.
- `docs/ops/app-check-and-public-pages.md`: register one token for the Android and iOS apps, keep it in `.env.dev` only, and treat it as a secret.

## Why

Debug builds on phones need a registered App Check debug token to use `getEventPage` and `sendSignInLink` (#240, #241). Each device's own token only shows in native logs, which a wireless iPhone barely surfaces. One token in the git-ignored `.env.dev` covers every device.

## Checked

- `flutter analyze`: no issues; `flutter test`: 1,808 passed.
- A release web build with `.env.dev` holds the web site key but not the debug token.
- On crewpoint-dev, the token (registered for both mobile apps) exchanges for an App Check token on iOS and Android, and `getEventPage` then answers `not-found` for an unknown slug instead of 401.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
