# Pull request #39: Fix settlements doubling the payee's credit in the ledger

- **State:** merged
- **Opened:** 2026-11-02 by sookoonspace
- **Closed:** 2026-11-03
- **Merged:** 2026-11-03
- **Branch:** `fix/settlement-payment-sign`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/39

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
- Recording a settlement corrupted balances: the payee was credited with the amount instead of having their credit reduced, so an event's balances no longer summed to zero.
- `recordSettlement` wrote the payee split as `-amount`, and `BalanceLedger` subtracts `split.amount`, so the two negatives added up. After Bob paid Alice $50, Alice showed +$100 instead of $0.
- This could change who gets told to pay. In a three-person probe, a later expense erased Alice's real $10 debt and left Dana collecting $30 instead of $40.

## Changes
- `expense_repository.dart`: new settlements are written with a positive payee split.
- `balance_ledger.dart`: the payment branch uses `split.amount.abs()`, so settlements already stored with a negative split now produce the correct balances.
- No data migration is needed. Stored documents stay as they are and are read correctly.

## Why tests missed it
The ledger tests used a positive payment split, while the repository test expected the negative one the app actually wrote. Each passed on its own.

## Tests
- Ledger: stored negative settlements reduce the payee's credit, and don't erase what the payee owes on a later expense.
- Repository: updated the write assertion to the positive split, and added an end-to-end test that a recorded settlement clears the debt in the ledger.
- All three new tests and the updated one failed before the fix.
- `flutter analyze`: no issues. `flutter test`: 865 passed, 4 skipped, 0 failed.

## Test plan
- [ ] On a device, settle a debt between two accounts and confirm both balances reach zero
- [ ] Open an event with a settlement recorded before this fix and confirm its balances are correct

🤖 Generated with [Claude Code](https://claude.com/claude-code)
