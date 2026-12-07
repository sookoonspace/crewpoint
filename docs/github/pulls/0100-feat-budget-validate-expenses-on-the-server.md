# Pull request #100: feat(budget): validate expenses on the server

- **State:** merged
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-03
- **Merged:** 2026-11-03
- **Branch:** `feat/server-validated-expenses`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/100

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Implements #49, part of Stage 1 (#44).

- **`saveExpense` callable:** the only way to create or edit a non-payment expense. It rejects non-positive or non-finite amounts, amounts over the maximum (default 10,000,000, or `settings.maxExpenseAmount`), splits more than 0.01 per split from the total, and payers or split users who are not members. It writes `involvedUids`.
- **Rules:** deny direct client create and update of expenses, apart from settlement payments, which #50 closes.
- **Form:** waits for the save instead of closing first. Without a connection it keeps what was entered, explains why, and offers retry. A retry keeps the same expense ID, so it cannot duplicate.

## Decisions worth a look
- **Existing people stay on edits:** someone who has left can remain on an expense being edited, so their share of a debt is not lost. Only newly added people must be members.
- **No-split donations:** allowed only when the payer is the event's only member, because that is what the form sends today.
- **Stricter than the Spec's list:** negative split amounts and duplicate people in splits are also rejected, since either could fake a balance.

## Test plan
- [x] `flutter analyze` and `dart run custom_lint`: no issues
- [x] `flutter test`: 884 passed, 4 skipped
- [x] `npm run build` and `npm test`: 214 passed
- [x] Acceptance: all 6 new FND-01 tests pass. FND-01 joins the finished list with #50
- [x] Existing negative payment splits stay readable

**Deploy note:** this needs `saveExpense` and the new rules deployed before the app can save expenses on a project. This PR deploys nothing.

Closes #49

🤖 Generated with [Claude Code](https://claude.com/claude-code)
