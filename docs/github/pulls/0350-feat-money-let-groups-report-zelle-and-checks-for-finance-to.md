# Pull request #350: feat(money): let groups report Zelle and checks for Finance to confirm

- **State:** merged
- **Opened:** 2026-12-09 by sookoonspace
- **Closed:** 2026-12-09
- **Merged:** 2026-12-09
- **Branch:** `feat/328-zelle-check-reports`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/350

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #328.

## What it does
- **My registration gets a Payments section** (Req 45). It shows:
  - the fee by person ("Amit (Adult) $150 · Riya (Child) $0"), any donation and the total;
  - each payment with its method, date and status (Paid, Pending, or Rejected with the reason), and any refunds;
  - the balance due in large type, with its status icon and colour;
  - the refund policy in one line;
  - the Zelle and check details with Copy buttons and no bank link (GAP-WED-15).
- **Reporting a payment** (Req 20, 16a): "I paid by Zelle" (amount, date, optional sender name) and "I'm mailing a check" (amount, date, number) call `reportPayment`.
  - A report becomes a pending `paymentReports/{id}`. Its fee part goes to `pending`: it shows apart, never counts as paid, and pauses reminders (`owesReminder` now takes `pending`).
  - The form refuses $0 or less, more than 10 times what's due and a future date, both in the app and on the server.
  - It needs a connection and is never queued. One idempotency key is used per sheet.
- **Finance decides** (Req 21) on the group's registration page, under Reported payments:
  - **Confirm** records the amount actually received as a ledger payment, split between fee and donation as Finance says (C-15).
  - **Reject** takes a reason. It emails `paymentReportRejected` to the contact in their language, and the group is unpaid again (C-14).
  - Both are logged without amounts, and a repeat records nothing.
- **Rules:** `paymentReports` can be read only with money.read, and no client can write it. A new index covers `registrationId` + `reportedAt`.

## Also
- `contactEmail` moved into `registration/contact.ts` so it can be shared.
- The report generator now accepts guide gaps (GAP-…) in `scenarios.json` and lists them in their own table, outside the totals.
- Fixed a flaky #327 check that matched "30000" inside timestamps.
- Added the #327 and #328 callables to the function registry.
- Committed the GitHub mirror for #327 and PRs #347–#349.

## Tests
- `npm run build`; `npm test`: 121 suites, 2130 tests pass.
- `flutter analyze` (no issues), `dart run custom_lint`, `flutter test`: 2178 pass.
- cspell and the naming guardrail pass.
- New tests:
  - `functions/test/money/reports.test.ts` (16), plus role matrix rows for `paymentReports`;
  - `test/app/features/money/my_money_test.dart` (10);
  - `test/journeys/payments_journey_test.dart` (13: a group reports Zelle and Finance confirms it, the form checks, offline, 320 px at 200% text in dark mode and Gujarati).
- Acceptance: C-03, C-14 and C-15 in `functions/test_acceptance/money.test.ts`; GAP-WED-15 in `test_acceptance/payments_test.dart`.
  - C-14, C-15 and GAP-WED-15 are now finished scenarios.
  - C-03 stays partial until receipts arrive (#332).
  - The report is regenerated, and every finished scenario is green.

## Deploy
Not deployed. The order is rules and indexes, then functions, then Hosting, on crewpoint-dev only, with the owner's approval.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
