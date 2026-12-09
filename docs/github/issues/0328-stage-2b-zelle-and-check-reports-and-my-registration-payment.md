# Issue #328: Stage 2B: Zelle and check reports and My registration Payments

- **State:** closed
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-09
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/328

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
Families report Zelle and checks; Finance confirms with the amount received or rejects with a reason; My registration gains its Payments section.

## Required context
- Spec #321 Requirements 20, 21, 45; L10, L32, L43; Requirement 16a for the forms' offline and validation states.
- `getMyRegistration` returns the family's own money (fee by person, donation, payments, reports, refunds, balance, Amount to pay, status).
- Zelle and check details from `settings.money.methods`, shown with Copy buttons and no bank deep link (GAP-WED-15).

## Acceptance criteria
- [x] "I paid by Zelle" (amount, date, optional sender name) and "I'm mailing a check" (number) create a Pending report through `reportPayment` (contact or linked adult); forms refuse $0 or less, more than 10 times the balance and future dates, and need a connection.
- [x] `confirmPaymentReport` (money.record) records the amount actually received, with Finance's split between fee and donation, as a ledger payment; `rejectPaymentReport` records the reason, emails `paymentReportRejected` in the family's language and returns the group to unpaid.
- [x] Pending money shows apart, pauses reminders and never counts as paid.
- [x] My registration's Payments section shows the fee by person ("Amit (Adult) $150 · Riya (Child) $0"), donation and total, each payment with method, date and status (Paid, Pending, Rejected with its reason), refunds, the balance due in large type with status icon and colour, I paid by Zelle, I'm mailing a check, and the refund policy line (Pay and Download receipt arrive with #330 and #332).
- [x] The group's Money section lists pending reports with Confirm and Reject.
- [x] GAP-WED-15 is added to `test_acceptance/fixtures/scenarios.json`.
- [x] Widget tests for the sheets and Payments section; robot journey: a family reports Zelle and Finance confirms it; acceptance tests C-03, C-14, C-15 and GAP-WED-15 named by ID.
- [x] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 6, 11
- Requirements: 20, 21, 45
- Testing Strategy: 2, 4, 5, 6
- Interview Ledger: L10, L32, L43

## Blocked by
- #327

## Comments

### sookoonspace on 2026-12-09

Merged in #350 after green CI and the owner's go-ahead. Not deployed yet: dev deploy waits for the owner's approval (rules and indexes, then functions, then Hosting).
