# Pull request #129: feat(events): limit Vendors and Observers, and add the role matrix

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/70-vendor-scope-rules`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/129

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part 1 of #70: the server side.

- **Rules**
  - Vendors and Observers read only tasks (and checklists) assigned to them, and expenses they paid or share in, unless their role holds `tasks.manage`, `money.read` or `expenses.readAll`.
  - Reading chat needs `chat.send`.
- **Pushes** go only to people who may read the record, through the new `functions/src/events/access.ts`, which mirrors the rules:
  - expense pushes (`onExpenseCreated`, now with a testable `handleExpenseCreated`)
  - urgent chat pushes
  - the digest's unread count
- **Role matrix:** every preset in the Req 26a table against every restricted path. `test/roleMatrix.test.ts` covers rules, and `test/events/roleMatrixCallables.test.ts` covers callables. The Owner can widen the Vendor and Observer roles.
- **WE-08:** the backend acceptance test passes. The scenario joins the finished list with the app PR.
- **Decisions recorded** on #44, #70 and #72, and in local copies:
  - No chat for Vendors or Observers unless the role is given `chat.send`.
  - Observers see only the event and its schedule.
  - #72's "Everyone in the event" includes them, so organizers can share final financials.

Tests: `npm run build` and `npm test` (760 passed). The acceptance suite has the same 13 planned gaps as `main`, plus WE-08 passing.

The app still reads every task and expense for Vendors and Observers, so their lists fail until part 2, which filters their queries. Nothing is deployed.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
