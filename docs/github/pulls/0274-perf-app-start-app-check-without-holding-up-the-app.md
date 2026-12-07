# Pull request #274: perf(app): start App Check without holding up the app

- **State:** merged
- **Opened:** 2026-11-26 by sookoonspace
- **Closed:** 2026-11-26
- **Merged:** 2026-11-26
- **Branch:** `perf/app-check-in-background`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/274

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

`main` starts App Check with `unawaited(AppCheckStarter.start())` instead of awaiting it before `runApp`.

## Why

In the #240 timeline after #273, the app started only after App Check had loaded Google's reCAPTCHA script on the web (about 0.8 s on the test connection). Nothing at startup needs a token any more: the event page shows the details embedded in the first page (#273), and the calls that need App Check (`sendSignInLink`, and `getEventPage` on a retry or later visit) come from a tap. `AppCheckStarter` already catches and logs its own failures.

Trade-off: a tap on "Email me a link" in the first second after opening could go without a token and be refused; tapping again works.

## Checked

`flutter analyze`: no issues; `flutter test`: 1,820 passed; `scripts/build_web.sh dev` builds. Timing on a normal connection is still to do (`docs/testing/load-baselines.md`).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
