# Issue #326: Stage 2B: Pricing and fees on every registration

- **State:** closed
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-08
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/326

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
The pure pricing rules in TypeScript and Dart with shared cases, applied by the server to every group however it arrives, stored on the registration's money document; the form's running "Fee so far", Review's server fee and the public page's price summary.

## Required context
- Spec #321 Requirements 7, 7a, 8, 9, 11–14; Technical Decision 2; L6, L7, L27, L29, L37, L43.
- Shared fixtures follow `attends()` (`functions/test/fixtures/attendance_cases.json`): `functions/src/money/pricing.ts`, `lib/app/features/money/domain/pricing.dart`, `functions/test/fixtures/pricing_cases.json`.
- Server paths: `submitRegistration`, `updateRegistration`, completion (`submitCompletion`), import (`onImportQueued`), groups added by hand (`saveGroup`/people saves).
- `registrations/{id}/money/current` is created here with the `fee` part (Technical Decision 1); amounts never go on the registration or group.
- Form: `RegistrationFormSpec`, `RegistrationFormScreen`; public page: `EventPageScreen`, `functions/src/registration/publicEvent.ts`, `eventPageHtml`.

## Acceptance criteria
- [x] TDD: pure pricing runs every case in `pricing_cases.json` on both sides: categories by age on the event's first day, uncategorised people, group price, cap, tiers by each person's pricing date, add-ons outside the cap, adjustments, never below $0, removing a person, adding a person later.
- [x] The server works out and stores the fee with its lines on registering, editing (added people at that day's rules, removed people taking their line away), completing by link, import and groups added by hand; clients never write fees (rules).
- [x] Later price changes leave stored fees alone.
- [x] `getRegistrationForm` and `getEventPage` return the price rules, ways to pay, donation box, refund policy and pay-by date (never the EIN or any group's money).
- [x] The form shows "Fee so far" per person as people are added; Review shows the server's fee, which wins on a difference.
- [x] The public event page shows the price summary in English and Gujarati ("$150 per adult (18+), children free; early-bird until Mar 1") and never how many have paid; the server-rendered first page shows it in English.
- [x] Personal RSVP links carry no fee.
- [x] Widget tests for the running total and Review; backend tests for every arrival path; acceptance test C-01 named by ID.
- [x] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 2, 4
- Requirements: 7, 7a, 8, 9, 11, 12, 13, 14
- Technical Decisions: 1, 2
- Testing Strategy: 1, 2, 4, 6
- Interview Ledger: L6, L7, L27, L29, L37, L43

## Blocked by
- #325

## Comments

### sookoonspace on 2026-12-08

Owner decisions (Dec 8, 2026):
- Groups added by hand or imported, in an event with prices, get a quiet registration marked as added by the organizer (as personal RSVP links already create one), holding the fee and later payments. It does not count toward capacity, keeps showing as "Added by organizer" on screens and exports, and a "complete your registration" link upgrades it in place.
- Delivered in several PRs: 1) pricing rules with shared examples; 2) server fees on every path and what the form and event page receive; 3) the form's "Fee so far", Review and the event page's price summary. One dev deploy at the end with the owner's OK.

### sookoonspace on 2026-12-08

Reopened: all code is merged (#343, #344, #345, #346), but #326 stays open until the owner approves and runs the dev deploy.

### sookoonspace on 2026-12-08

Done: #343, #344, #345 and #346 merged after green CI. Deployed to crewpoint-dev on Dec 8, 2026 with the owner's approval from c98ae44: Firestore rules (registration money read only with money.read), all functions (new quoteFee, onFeePeopleWritten, onPricesSet), then Hosting. quoteFee answers 401 unsigned. Staging and live untouched.
