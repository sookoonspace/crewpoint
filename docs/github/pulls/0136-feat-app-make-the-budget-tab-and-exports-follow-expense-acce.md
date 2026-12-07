# Pull request #136: feat(app): make the Budget tab and exports follow expense access

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/money-leaks-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/136

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #73 (app side; the server side was #135).

## What changes
- **Global Budget tab:**
  - In an event where you can't read every expense, your debts and totals come from `getMyBalance`, which works them out from all the expenses.
  - They show even when none of that event's expenses are visible to you, which the old local calculation skipped.
  - If the server can't be reached, that event is left out and the other events still show.
- **PDF export:** `runExpenseExport(ledger:)` takes the page's limited ledger, so a limited member's report shows only their own balance and transfers. The expense list was already only what they can read. `buildReport` can now be swapped in tests.
- **CSV export:** lists only the expenses you can read, with no balances, so it needed no change.
- **H-05** joins the finished list: every part is done across #70–#73.

## Tests
- Global tab: debts from the server with no expense in view, and other events still showing when the server is offline.
- Export: the full ledger with full access, and only your own balance with limited access.
- `flutter analyze` and `custom_lint` are clean. `flutter test`: 1,213 passed.

One run had `global_inbox_provider_test` "unreadCount counts only other-sender messages…" fail once. It passed on the full rerun and three times on its own. It's a timing-based test this PR doesn't touch.

## Not deployed
Ask before dev.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
