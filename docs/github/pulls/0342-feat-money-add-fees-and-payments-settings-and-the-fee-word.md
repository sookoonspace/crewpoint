# Pull request #342: feat(money): add Fees and payments settings and the fee word

- **State:** merged
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-08
- **Merged:** 2026-12-08
- **Branch:** `feat/money-settings`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/342

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #325 (Spec #321 Req 1, 3, 15, 44, 53; Technical Decision 1). The work item stays open until this merges and, with your approval, reaches dev.

## Server
- `saveMoneySettings` (`money.refund`) saves `settings.money`. The pure `parseMoneySettings` (`functions/src/money/settings.ts`) checks it against the event's categories and sessions and refuses with `reason: "invalid"`. It covers prices (`byCategory`, `uncategorised`, `perGroup`, `groupCap`, date `tiers`, `addOns` by session), `methods` (card, Zelle with `to`/`name`, check with `payee`/`address`, cash, pay at check-in), `processingHelp`, `paymentToConfirm`, `payBy`, `partPayments` with `minimum`, `donation`, `refundPolicy` and `receipt`. Changes are logged to `settingsLog`.
- Refusals:
  - `currencyUnsupported` outside USD, EUR, GBP, CAD, AUD and INR (JPY has no cents).
  - `stripeNotReady` when turning on "Payment needed to confirm" without `moneyAccount/current.status == "ready"`. No account is Ready until #329.
- Rules refuse any client change to `settings.money`; `roleMatrix.test.ts` checks every role.
- Templates set ways to pay as yes or no only, checked by `validateTemplateMoney`:
  - Convention: card, Zelle, check, pay at check-in.
  - Cricket and Golf: card, Zelle, check.
  - These templates' versions are bumped, and `moneyOf(event)` applies their defaults.
- `changeEventCurrency` refuses with `moneyExists` once the event has prices (a $0 price counts) or any expense, ledger entry, payment report or receipt.
- The public view gains `waysToPay`: none without prices, and card only when Ready.
- The `charge` label becomes `fee` (Fee/Fees, ફી). The spelling list, terms page and review sheet are updated; the sheet now has 975 items.

## App
- Fees and payments (`settings/money`, `MoneySettingsScreen`):
  - Opens with `event.manage` or `money.refund`, saves with `money.refund`, and is read-only otherwise.
  - Event settings links to it; a hub entry reaches it for Finance, who can't open Event settings.
  - Hidden for currencies without cents.
  - Card shows Not connected and Not available yet, and "Payment needed to confirm" can't be turned on.
  - Gujarati boxes for the donation text and tier names.
  - Problems show beside their fields.
- The event page lists the ways to pay, with cash as "Pay cash at check-in".
- `MoneySettingsStrings` and the event page's new strings are in English and Gujarati (ARB).

## Checks
- `npm run build`; `npm test`: Test Suites 113 passed, Tests 1,961 passed. One template-version assertion was updated after the full run and rerun on its own.
- `flutter analyze`: 0 issues. `dart run custom_lint`: none. `flutter test`: 2,077 passed. Naming guardrail, cspell, Gujarati spelling and ARB completeness pass.
- `flutter test test_acceptance/`: only K-03, U-02 and U-03 are red, the same as `main`, and none is in `finished_scenarios.json`.

Also mirrors #324 and PRs #340 and #341 into `docs/github/`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
