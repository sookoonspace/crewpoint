# Pull request #134: feat(app): add the Who can see expenses screen

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/expense-access-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/134

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #72 (app side; the server side was #133).

## What changes
- **Who can see expenses** (Event settings → `settings/expenses`), for anyone with `event.manage`:
  - Three options: Everyone (with an "Also show Observers and Vendors" switch, off by default), Only people involved, and Selected roles and people.
  - Roles and people are listed by name. Anyone whose role already reads money is not offered, since they always see everything.
  - Choosing nobody is allowed, with a note explaining who still sees everything.
  - Before access narrows, a warning says how many people will lose it.
  - States: loading, load failed with retry, no access, saving, saved. A failed save keeps the choice and lets you retry. Leaving with unsaved changes asks first.
- **Event settings** shows a "Who can see expenses" entry with the current option.
- **Access in the app:**
  - `readsAllExpenses` checks only `money.read` and `expenses.readAll`, so the expense query (all expenses, or only the ones you share in) follows the setting live. The mirror reset from #70 still applies.
  - Older events without member documents follow the setting too.
- **Your own balance:** without full access, the event budget page shows only your balance and your transfers, from `getMyBalance`. Totals count only the expenses you can see. The leave warning also uses the server balance.
- **Seams:** `MemberCalls.setExpenseAccess` (the fake recalculates members as the server does), and `myBalanceCallProvider`.

## Left for #73
The global Budget tab, PDF/CSV exports and pushes still work balances out from the expenses you can see. #73 makes them follow access ("no money leaks elsewhere").

## Tests
- `ExpenseAccess` model tests, mirroring the server's.
- Journey tests for the new screen: default state, narrowing with a count, nobody chosen, widening with no warning, failed save and retry, unsaved changes, no access.
- UI role matrix: a limited Participant sees only their own expenses and the server balance. A full reader works balances out locally and never calls the server.
- Leave warning for a limited member.
- `flutter analyze` and `custom_lint` are clean. `flutter test`: 1,208 passed.

## Not deployed
Ask before dev.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
