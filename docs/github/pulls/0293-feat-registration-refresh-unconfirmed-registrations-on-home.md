# Pull request #293: feat(registration): refresh unconfirmed registrations on home

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/home-refresh-waiting`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/293

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Follows #292. Home read the registrations that aren't confirmed yet only when it opened, so an offer made while it was on screen didn't show until you left and came back.

## What

- **Back to the foreground:** `myWaitingRegistrationsProvider` reads again whenever the app returns to the foreground, through the existing `AppLifecycleSource` seam. On the web, that's when the tab is shown again.
- **Pull to refresh** on home, on the list and on the empty state. My events already stream live, so it re-reads the unconfirmed registrations.
- CLAUDE.md is updated.

## Tests

- `my_waiting_provider_test.dart`: a resume reads again, and a pause doesn't; pulling home down shows a new offer.
- Dashboard tests still pass. `flutter test`: 1,930 passed. `flutter analyze` and `dart run custom_lint`: no issues.

App-only: Hosting is the only deploy it needs.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
