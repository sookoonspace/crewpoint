# Pull request #225: feat(budget): show Budget as list and detail in the new look (#202)

- **State:** merged
- **Opened:** 2026-11-19 by sookoonspace
- **Closed:** 2026-11-20
- **Merged:** 2026-11-20
- **Branch:** `feat/budget-list-detail`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/225

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #202 (Spec #186).

## What changes
- **List and detail from 840 px:** the new route `budget/:expenseId` shows the Budget list with that expense beside it and its row selected, through `CpListDetail`. The summary and settle-up stay above the expenses. The page comes from `expensePage`, which the test harness shares. Nothing chosen shows "Select an expense to see details". Below 840 px the expense is a page of its own.
- **Expense page (new):**
  - the amount
  - who paid and the date
  - how it's shared, with the per-person share
  - the receipt
  - settlements marked Paid

  Edit opens in place, so switching to another expense with unsaved edits asks first. Delete is confirmed in a `CpDialog`. Settlements can be deleted but not edited.
- **Event Budget:**
  - a Spent card
  - a "Your balance" card ("You owe $30 · You owe Olivia $30", with Settle up when you owe)
  - Balances
  - Settle up
  - Expenses, which now include settlements as "Ravi paid Priya" with the green Paid chip

  "+" moved into the top bar, and Export opens a sheet.
- **Status colours:** settlements show green "Paid" and settled balances green "settled". What someone owes shows as an amber chip, each with its icon. Nothing in Budget is "overdue", so red isn't used.
- **Expense form:** it's now a full page in the Person form's pattern: close, cards for the amount, description, donate switch, split and receipt, and save in a bottom bar. It keeps its keys, its validation, and retry with the same ID.
- **Budget tab:** balance cards per currency, debts in a card (owed amounts amber, with Settle Up), and recent expenses. A recent expense now opens that expense.
- **Sheets and smaller pieces:**
  - The settle sheet, the fallback sheet and the receipt viewer use `showCpSheet` and `CpButton`.
  - "Donated" is a `CpTag`.
  - Every message goes through `context.strings`.
- **Limited readers** (no `money.read` or `expenses.readAll`) still get their balance from `myBalanceProvider`.
- **Guard list:** 11 budget files leave the guard test's not-yet-migrated list.

## Differences from the mockup
- **Spent card:** events have no budget target, so it shows the total and the number of expenses, without "of $6,000" or a bar.
- **Balances:** there's no "All 12 ›" link. Large events keep the existing note, and show you plus the 20 largest balances.
- **Settle up:** the who-pays-whom section stays, because it's where people settle for others and for those who have left.
- **Expense rows:** Edit and Delete moved from each row's menu to the expense's own page.

## Tests
- `flutter analyze`, `dart run custom_lint`, the naming guardrail and `flutter test` (1,765 tests) pass.
- **New journey:** `test/journeys/budget_list_detail_journey_test.dart` covers:
  - the summary above the list, with the prompt when nothing is chosen
  - a shared link opening with that expense selected
  - choosing rows
  - unsaved edits asking first (keep, then discard)
  - the phone full page
  - narrowing to a full page
- **New test:** `expense_detail_screen_test.dart` covers the share, Edit and Delete, and settlements showing Paid without Edit.
- **Updated tests,** only where a widget changed:
  - the menu tests moved to the detail
  - button and avatar types changed
  - the discard dialog keys changed
  - rows are scrolled into view now the list is longer
- I checked the screens as rendered images: phone in light and dark, the laptop split, edit beside the list, and 320 px at 200% text, where amounts move under the title.
- No golden changes and no deploy.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
