# Issue #325: Stage 2B: Money words and Fees and payments settings

- **State:** closed
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-08
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/325

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
The `fee` word and the event's money settings: `settings.money` saved through `saveMoneySettings`, and the Fees and payments screen in Event settings for prices, ways to pay (with Zelle and check details), processing-fee help, the "Payment needed to confirm" switch, pay-by date, part payments and minimum, donation box, refund policy and receipt details. Templates set ways to pay. Priced events are limited to supported currencies and the currency locks once money exists.

## Required context
- Spec #321 Requirements 1, 3, 15, 44, 53; Technical Decision 1 (`settings.money`); L1, L5, L17, L20, L31, L43.
- Label defaults: `functions/src/shared/label_defaults.json` (`charge` becomes `fee`: "Fee"/"Fees", Gujarati ફી); add ફી to `docs/i18n/gujarati_terms.json` and rerun `scripts/gujarati_review_pdf.py`.
- Follow `saveRegistrationSettings` (`functions/src/registration/settings.ts`, `settingsLog`) and `RegistrationSettingsScreen` for the screen pattern; `changeEventCurrency` gains the refusal.
- Templates in `assets/templates/` (then `npm run gen:templates`); Convention: card, Zelle, check, pay at check-in; templates never set prices or amounts.
- Stripe status on the screen arrives with #329; until then card shows as unavailable.

## Acceptance criteria
- [x] The `charge` label key becomes `fee` with "Fee"/"Fees" and ફી; events may rename it; the spelling list and review PDF include ફી.
- [x] `saveMoneySettings` (money.refund) validates and saves `settings.money` (prices `byCategory`, `uncategorised`, `perGroup`, `groupCap`, `tiers`, `addOns`; `methods`; `processingHelp`; `paymentToConfirm`; `payBy`; `partPayments` with `minimum`; `donation`; `refundPolicy`; `receipt`), logging to `settingsLog`; clients cannot write it (rules).
- [x] "Payment needed to confirm" can be switched on only while the Stripe account is Ready (refused with `details.reason: "stripeNotReady"`).
- [x] Fees and payments (`settings/money`) opens with `event.manage` or money.refund, saves only with money.refund, and shows each section of Requirement 44 with English and Gujarati boxes where the event's languages include `gu`; it is hidden for currencies without two decimal places or unsupported by Stripe.
- [x] Cash on shows families "Pay cash at check-in"; templates' ways-to-pay defaults apply to new events; `validateTemplate` checks them.
- [x] `changeEventCurrency` refuses with `moneyExists` once the event has prices or any money record.
- [x] Widget tests for the screen (permissions, sections, validation) at 320 px with 200% text, dark mode, English and Gujarati; backend tests for validation, permissions, the currency lock and the Ready rule.
- [x] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 3, 15
- Requirements: 1, 3, 15, 44, 53
- Technical Decisions: 1
- Testing Strategy: 2, 4
- Interview Ledger: L1, L5, L17, L20, L31, L43

## Blocked by
None - ready to start

## Comments

### sookoonspace on 2026-12-08

Done in #342 (merged after green CI and the owner's go-ahead). Deployed to crewpoint-dev on Dec 8, 2026 with the owner's approval: functions (saveMoneySettings new; changeEventCurrency, getEventPage, eventPageHtml, createEvent and the rest updated), Firestore rules, then Hosting (build cc32b84). Staging and live untouched.
