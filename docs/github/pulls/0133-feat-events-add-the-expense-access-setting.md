# Pull request #133: feat(events): add the expense access setting

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/expense-access-backend`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/133

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #72 (server side). The settings screen and the app queries follow in a second PR.

## What changes
- **The setting:** `events/{id}.settings.expenseAccess` has three options.
  - `everyone`: all contributors. Observers and Vendors are included only with `includeNonContributors`, as decided today.
  - `involved`: people read only what they paid for or share in.
  - `selected`: the chosen `roleIds` and `uids`.
  - An event without a setting counts as `everyone`, so current events behave as they did before.
- **Changing it:**
  - `setExpenseAccess` needs `event.manage`.
  - It logs `from`, `to`, `changedBy` and `changedAt` to `settingsLog`, which `event.manage` can read.
  - It recalculates `expenses.readAll` on every member document, in transactions that read the event again, so a role change made meanwhile is never undone.
  - Clients cannot write the field directly.
- **On member documents:** `memberDoc` and `rebuildMember` now take the event's access, so every join, role change, crew change and migration applies it.
- **Rules:** anyone can read an expense they paid for or share in. Reading every expense needs `money.read` or `expenses.readAll`. Writes are unchanged.
- **Balances:** `getMyBalance` returns your net balance and the transfers that involve you, worked out from all expenses. `ledger.ts` mirrors the app's `BalanceLedger`.
- **Migration:** existing member documents are recalculated (a new `permissions` count). Dev needs the script run again before these rules go out.

## Tests
- **Rules:** every option (Everyone, Everyone with the switch on, Only involved, Selected roles and people, Selected with nobody) × every preset. Each checks reading every expense, reading their own, the `involvedUids` query, and that no writes are granted.
- **Callables:** permission checks, recalculation, change log, retry safety, and a later role change following the setting.
- **Balances:** a limited member's balance, and transfers that involve only them.
- **Acceptance:**
  - The convention fixtures now use the Convention default (Selected, nobody).
  - Every H-05 check passes. H-05 waits for #73 before joining the finished list.
  - H-06 passes and joins the finished list.
- `npm test`: 898 passed. `npm run build` passes.

## Not deployed
Ask before dev.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
