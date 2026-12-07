# Pull request #135: feat(events): keep amounts out of chat for limited expense access

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/money-leaks-backend`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/135

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #73 (server side). The app side follows.

## What changes
- **Settlement notices (Req 38f):** \`recordSettlement\` writes the amount into the chat notice only when everyone who can read chat can also read every expense. That is the case under Everyone. Otherwise the notice says "Settled up with a member", while the payment itself keeps its amount.
  - This is slightly stricter than "unless the option is Everyone": an Everyone event where an Observer or Vendor has been given chat also leaves the amount out, since they can't read expenses.
- **Expense pushes:** they already went only to people who may read the expense (#70, #72). New tests cover Only people involved, Selected roles and people, and the amount reaching only readers.
- **Dispute pushes:** checked. They go to the other party, who shares the payment, and carry no amount.
- \`access.ts\` gains \`readsAllExpenses\` and \`chatShowsAmounts\`.

## Tests
- \`npm test\`: 906 passed. \`npm run build\` passes.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
