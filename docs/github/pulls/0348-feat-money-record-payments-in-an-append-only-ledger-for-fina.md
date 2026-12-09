# Pull request #348: feat(money): record payments in an append-only ledger for Finance

- **State:** merged
- **Opened:** 2026-12-09 by sookoonspace
- **Closed:** 2026-12-09
- **Merged:** 2026-12-09
- **Branch:** `feat/money-ledger`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/348

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #327 (second of three PRs; stacked on #347).

## What it does
- **Money record** (`functions/src/money/record.ts`): every money change goes through `writeMoney` in the caller's transaction:
  - an append-only `ledger` entry, its ID the hash of the idempotency key, so a retry records nothing;
  - the balance, Amount to pay, outstanding, Refund due and payment status on `registrations/{id}/money/current`;
  - `moneyTally/current` moved by the difference from what the registration counted before;
  - only `paymentStatus` (never an amount) copied onto the registration, group and people.
- Registering, editing, completing and pricing a group added by hand all go through it, and `onMoneyRegistrationStatus` follows status changes (approve, waitlist, cancel).
- **Finance callables** (`functions/src/money/finance.ts`): `recordPayment` (cash or check; a check needs its number), `adjustFee` (amount and reason), `setNoFee`, `applyNewPrices` (money.refund, chosen groups). Each writes the ledger and a change log entry without amounts.
- **Who sees money:** `getGroupRegistration` and `getRegistrationSummary` open with `registrations.manage` or money.read; the Money section and summary line go only to money.read.
- **Rules and indexes:** `ledger` and `moneyTally` read with money.read, never written by clients; `paymentStatus` locked on people; indexes for the Payment filter and the money history.

## Tests
- `npm run build`; `npm test`: 120 suites, all passing.
- `test/money/finance.test.ts`, including a check that only the money record creates ledger entries and nothing updates them.
- Role matrix: ledger, money totals and payment status for every preset.
- Acceptance: C-04 and C-11 pass and join the finished list; C-08 partial (a changed age cutoff doesn't move people already registered).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
