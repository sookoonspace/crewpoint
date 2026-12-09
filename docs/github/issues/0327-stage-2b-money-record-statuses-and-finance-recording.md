# Issue #327: Stage 2B: Money record, statuses and Finance recording

- **State:** closed
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-09
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/327

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
The append-only `ledger`, `moneyTally` and derived money state; pure allocation, balance, Amount to pay and status rules; Finance's Record payment, Adjust fee, No fee and Apply new prices; the Money section on a group's registration page, the Registration summary's money line and People's payment status and filter, all reachable with money.read.

## Required context
- Spec #321 Requirements 2, 9, 10, 22, 29a, 30, 46, 48, 49; Technical Decisions 1, 3; L1, L7, L17, L25, L33, L37, L40, L43.
- Finance preset (`functions/src/shared/role_presets.json`) holds money.read, money.record, money.refund but not `registrations.manage` or `event.manage`: `getGroupRegistration` and `getRegistrationSummary` accept either permission; registration actions stay `registrations.manage`.
- Roster chips follow the Registration and Missing waiver chips (`RosterFilters`, `RosterQuery`, an index `paymentStatus` + `sortName`, replacing the other filters).
- Every ledger write carries an `idempotencyKey` and updates `moneyTally` and the money document in the same transaction.

## Acceptance criteria
- [x] TDD: pure fee-first allocation, balance due, Amount to pay, Refund due and the status order of Requirement 2 run shared cases on both sides.
- [x] `ledger` entries are created only by the server, never updated or deleted (rules and a test that no code path updates them); a repeated idempotency key records nothing new.
- [x] `recordPayment` (money.record; cash or check with method and reference), `adjustFee` (money.record; amount and reason), `setNoFee` (money.record) and `applyNewPrices` (money.refund; chosen groups) write the ledger and change log; No fee groups get no reminders.
- [x] A group whose payments exceed its fee shows Refund due; nothing is refunded automatically.
- [x] Only `paymentStatus` (no amounts) is on the group and registration; the money document, ledger and tally need money.read; someone with only `registrations.manage` or `participants.read` sees no amounts (rules tests).
- [x] The group's registration page opens with `registrations.manage` or money.read and gains the Money section (breakdown, Record payment, Adjust fee, No fee, Apply new prices, money history); someone with only money.read sees no registration actions.
- [x] The Registration summary opens with either permission and shows "$2,550 billed · $1,650 paid · $300 pending · $600 outstanding" opening the Money screen (a placeholder until #337).
- [x] People rows show the payment status with icon and colour; the Payment filter (money.read) shows one status.
- [x] Widget tests for the Money section, summary line and filter; robot journey with a Finance-only member recording a cash payment; acceptance tests C-04, C-08, C-11 named by ID.
- [x] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 11, 13
- Requirements: 2, 9, 10, 22, 29a, 30, 46, 48, 49
- Technical Decisions: 1, 3
- Testing Strategy: 1, 2, 4, 5, 6
- Interview Ledger: L1, L7, L17, L25, L33, L37, L40, L43

## Blocked by
- #326

## Comments

### sookoonspace on 2026-12-09

Built in #347, #348 and #349. C-04 and C-11 pass and are in the finished list. C-08 passes for a changed price (stored fees stay until Finance applies new prices to chosen groups) but is recorded as partial: a changed age cutoff doesn't move people already registered. That's an owner decision on the to-do list. Merge of #349, the dev deploy and the Claude Docs updates are still to come.
