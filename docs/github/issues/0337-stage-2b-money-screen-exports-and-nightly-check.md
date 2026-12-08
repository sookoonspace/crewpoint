# Issue #337: Stage 2B: Money screen, exports and nightly check

- **State:** open
- **Opened:** 2026-12-08 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/337

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
The Money screen with totals, Overdue and Refund due lists, reconciliation differences and every group paged with search; CSV and PDF exports; the nightly comparison with Stripe and Mark resolved.

## Required context
- Spec #321 Requirements 47, 50; Technical Decisions 1 (`moneyTally`, `moneyChecks`), 3, 7, 9; L19, L25, L28, L43.
- Paging through People's payment filter (#327), 50 at a time by `sortName`; CSV cells through `neutraliseCsvCell`/`toCsv`; PDF reports through the renderer from #324.
- The nightly check runs after the 03:00 tally recount and reads only activity carrying this event's and project's metadata.

## Acceptance criteria
- [ ] The Money screen (`money`, money.read, hub entry) shows fees billed, paid, pending, outstanding fees, refunded, donations pledged and received, card fees gross and net, from `moneyTally/current`.
- [ ] Overdue and Refund due lists; every group with its payment status, paged 50 at a time and searchable by name, opening its registration page (desk payments by name search); nothing loads every group at once.
- [ ] `exportMoney` exports every payment and refund and each group's balance as CSV and as PDF reports.
- [ ] The nightly check compares each connected account's tagged Stripe activity with the ledger, stores differences in `moneyChecks/{date}`, alerts Finance, and lists them until Mark resolved (`resolveMoneyCheck`, money.record, with a note).
- [ ] Backend tests for totals, exports, the check (matches, differences, untagged activity ignored) and resolve; widget tests for the screen states (loading, empty, error, offline); acceptance test C-20 named by ID.
- [ ] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [ ] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [ ] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 13, 14
- Requirements: 47, 50
- Technical Decisions: 1, 3, 7, 9
- Testing Strategy: 2, 3, 4, 6
- Interview Ledger: L19, L25, L28, L43

## Blocked by
- #324
- #327
- #330
