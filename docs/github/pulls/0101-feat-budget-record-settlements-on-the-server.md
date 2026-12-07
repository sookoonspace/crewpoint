# Pull request #101: feat(budget): record settlements on the server

- **State:** merged
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-03
- **Merged:** 2026-11-03
- **Branch:** `feat/record-settlement-callable`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/101

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Implements #50, part of Stage 1 (#44). Finishes FND-01 and FND-02.

- **`recordSettlement` callable:** writes the payment and its chat notice together under one ID. The server writes the notice text, so the amount and wording cannot be forged. Sending the same settlement again changes nothing, which also fixes the notice retry that rules denied.
- **Rules:** deny all direct client expense create and update, and any client message with a `kind` field. `settlement` and `settlement_disputed` are now written only by the server.
- **Client:** removes `postSettlementNotice`. A failed payment used to fail silently. It now explains, and offers retry with the same ID when there is no connection.

## Decisions worth a look
- **Settlements are limited to the caller as payer**, matching the current UI. Recording on a departed person's behalf arrives in #57.
- **Same maximum as expenses:** 10,000,000, or `settings.maxExpenseAmount`.
- **Self-payment is rejected.**

## Test plan
- [x] `flutter analyze` and `dart run custom_lint`: no issues
- [x] `flutter test`: 891 passed, 4 skipped, including the real page from Settle through to retry
- [x] `npm run build` and `npm test`: 238 passed
- [x] New rule tests fail against the old rules, and pass against the new ones
- [x] Gate: FND-01, FND-02, GE-05, H-07 and N-00 are green

**Deploy note:** `saveExpense`, `recordSettlement` and the new rules must be deployed together with the app. This PR deploys nothing.

Closes #50

🤖 Generated with [Claude Code](https://claude.com/claude-code)
