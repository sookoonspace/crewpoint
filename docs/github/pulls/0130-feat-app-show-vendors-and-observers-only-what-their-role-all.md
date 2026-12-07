# Pull request #130: feat(app): show Vendors and Observers only what their role allows

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/70-vendor-scope-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/130

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part 2 of #70: the app side. #129 has the rules side.

- **Queries follow access:**
  - `taskReadScopeProvider` and `expenseReadScopeProvider` pick each person's queries from their live access.
  - Vendors and Observers list with `where assigneeId == me` and `involvedUids array-contains me`, the queries the rules allow, on both the Drift mirror and the web stream.
  - A mirror restarts when access changes, and drops rows it no longer returns.
  - Task counts on the dashboard follow the same scope.
- **Chat:** without `chat.send`, the hub entry and inbox rows are hidden. Opening the chat link directly shows the no-access view.
- **UI role matrix** (`test/journeys/role_matrix_ui_test.dart`): every preset against the hub, tasks, budget and chat. A Vendor given `chat.send` sees chat straight away. I checked the test fails when the task scope is switched off.
- **WE-08:** the app acceptance test is added, and WE-08 is on the finished list. Both halves pass.
- **Unit and repository tests:** the `EventModel` read helpers, task and expense scopes, and scoped counts.

Tests:
- `flutter analyze` and `dart run custom_lint` are clean.
- `flutter test`: 1,177 passed.
- The acceptance gate passes with 29 finished scenarios.

Closes #70. The committee money rows land with #71 and #72, as noted on the issue. Nothing is deployed.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
