# Issue #336: Stage 2B: Reminders, pay at check-in and Finance alerts

- **State:** open
- **Opened:** 2026-12-08 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/336

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
Scheduled balance reminders and Send reminders now, the `money` push category, the pay-by date and Overdue, pay at check-in with its own message, immediate Finance alerts, and the daily Finance summary with mute.

## Required context
- Spec #321 Requirements 23, 41, 42, 43; Technical Decisions 3, 8, 9; L8, L18, L28, L34, L43.
- Scheduled functions use an injected clock in their pure parts (as `onOffersScheduled`); push through `sendCategorizedPush`.

## Acceptance criteria
- [ ] TDD: the pure reminder schedule (7 days after registering, every 14 days, once 14 days before the event; restart on a rise or a partial payment; stop while paid, pending, No fee or pay at check-in; fee balance only).
- [ ] Reminders email `balanceReminder` (with a Pay button to CrewPoint) and push in the `money` category, in the contact's language; `sendBalanceReminders` (money.record) sends now.
- [ ] `setPayAtCheckIn` (contact or linked adult, where allowed) sets and undoes pay at check-in; such groups are never overdue, get no reminders and get one `balanceAtCheckIn` message 14 days before the event.
- [ ] The pay-by date shows on My registration, receipts and reminders; after it unpaid groups are flagged overdue with no automatic action.
- [ ] Finance (money.record) gets `financeAlert` by email and push for chargebacks, reconciliation differences, refund requests and failed refunds, and one `financeDailySummary` a day unless muted through `setFinanceSummaryMute`.
- [ ] Backend tests for the schedule, stops, overdue, alerts and mute; email templates in both languages; acceptance tests C-09, C-12, C-16 named by ID.
- [ ] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [ ] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [ ] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 9, 14
- Requirements: 23, 41, 42, 43
- Technical Decisions: 3, 8, 9
- Testing Strategy: 1, 2, 6
- Interview Ledger: L8, L18, L28, L34, L43

## Blocked by
- #327
