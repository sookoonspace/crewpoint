# Pull request #270: docs(testing): record the event page and sign-in checks on dev

- **State:** merged
- **Opened:** 2026-11-25 by sookoonspace
- **Closed:** 2026-11-25
- **Merged:** 2026-11-25
- **Branch:** `docs/registration-checks-2026-11-25`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/270

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Records the Nov 25 checks on crewpoint-dev for #240 and #241 (test event `checks-2026`):

- `docs/testing/load-baselines.md`: 5 timed runs (Fast 4G, 4x CPU, empty cache): content 0.63 s median (budget 4 s ✅), app ready 13.4 s (budget 6 s ❌), first field not yet (#242). Findings: the 4.7 MB download, the first page going blank under Flutter's canvas, a real Android phone staying blank, App Check's 0.5 score cut-off with a one-day lock-out, the 875 KB PNG cover. Browser table: desktop Chrome and Safari pass; Android Chrome blank; iOS Safari, Edge and Firefox not yet.
- `docs/ops/sign-in.md`: 8 of 12 checks pass (email link same and second device, wrong email refused, used link, Android with and without the app on the emulator, US SMS, other countries refused by the app, one account per email); iPhone (needs Xcode for iOS 27) and Canadian and UK numbers still to do.

Docs only.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
