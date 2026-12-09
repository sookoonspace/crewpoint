# Pull request #349: feat(money): show Finance each group's money and payment status

- **State:** merged
- **Opened:** 2026-12-09 by sookoonspace
- **Closed:** 2026-12-09
- **Merged:** 2026-12-09
- **Branch:** `feat/money-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/349

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #327 (third of three PRs, after #347 and #348).

## What it does
- **Group registration page** (`people/registration/:groupId`): opens with `registrations.manage` or money.read. The registration actions need `registrations.manage`. The new **Money section** needs money.read and shows:
  - payment status with icon and colour; paid, pending, Amount to pay and Refund due
  - the fee person by person, with adjustments and No fee
  - Record payment (cash or check; a check needs its number), Adjust fee (amount and reason) and No fee / Charge the fee again (confirmed)
  - Apply new prices (money.refund, only when the fee would change)
  - the money history
  
  Groups added by hand show their money to Finance too. Each sheet makes one idempotency key, so a retry never records twice.
- **Registration summary:** opens with either permission. money.read sees the line "$2,550 billed · $1,650 paid · $300 pending · $600 outstanding", which opens `money`, a placeholder until #337. The desk's lists, links and reminder stay with `registrations.manage`.
- **People:** money.read sees each row's payment status with its icon, plus a Payment filter (index `paymentStatus` + `sortName`; it replaces the other filters).
- **Entry points:** the hub's Registration entry and the group sheet's See registration show for either permission. The change log names the new money actions.
- **Strings:** `MoneyStrings` in English and Gujarati, and the Gujarati review PDF is regenerated.
- **Docs:** CLAUDE.md, "What CrewPoint Can Do" and the to-do list are updated, with a new owner decision on age cutoff changes (C-08). The GitHub mirror is updated for #347 and #348.

## Tests
- `flutter analyze` and `dart run custom_lint`: no issues. Naming guardrail and cspell pass.
- `flutter test`: 2,155 pass.
- New tests:
  - `test/journeys/money_journey_test.dart` (`MoneyRobot`): a Finance-only member records cash (C-04); the check number is checked; adjust and No fee; Apply new prices; refusals; the desk sees no money; a group added by hand; the summary line; the Payment filter; and 320 px at 200% text in dark mode in English and Gujarati.
  - `test/app/features/money/group_money_test.dart`: parsing.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
