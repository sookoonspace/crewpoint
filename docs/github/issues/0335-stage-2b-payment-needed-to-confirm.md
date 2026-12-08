# Issue #335: Stage 2B: Payment needed to confirm

- **State:** open
- **Opened:** 2026-12-08 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/335

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
The `awaitingPayment` status with its 30-minute hold, released only when the payment page is known closed and unpaid; late payments confirm if room remains or are refunded; card only at submit; offers that wait for payment; every existing path updated for the new status.

## Required context
- Spec #321 Requirements 24, 25, 25a, 25b, 26; Technical Decision 10 (the list of existing paths); L8, L11, L12, L43.
- Tally and offers: `allocate.ts`, `offers.ts`, `recountTally`, `computeStats`, `getMyWaitingRegistrations`, `RegistrationStatusIcon`, roster export, `updateRegistration`, `cancelRegistration`, merge and duplicates, `applyRegistrationMembership`.
- Emails `placeNotKept` (also with a refund) and `lateOfferRefunded`.

## Acceptance criteria
- [ ] With the setting on, submit offers card only, holds the places as `awaitingPayment` for 30 minutes with a 30-minute payment page, and a confirmed payment of the Amount to pay (or at least the minimum with part payments) moves it to submitted, or pending with review on.
- [ ] A hold is released only on `checkout.session.expired` or after the gateway confirms the page closed and unpaid; release frees the places, returns the registration to a saved draft and emails "Your place wasn't kept".
- [ ] A payment arriving after release confirms the registration if the places are free, otherwise it is refunded automatically with the email; a payment after an offer expired is refunded automatically (`lateOfferRefunded`); these are the only automatic refunds.
- [ ] Waitlisted groups are never asked to pay; with the setting on, Accept opens the payment page, the offer keeps its expiry, and the place is confirmed only on payment.
- [ ] Each existing path treats `awaitingPayment` as Technical Decision 10 says (counts, recount, offers, home "Finishing payment", icons, export, `paymentOpen` refusal, cancel, merge, membership).
- [ ] Backend tests: hold and release, payment at the edge of release with and without room, offer racing expiry, each path; robot journey: a held place expires; widget tests for home and My registration states.
- [ ] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [ ] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [ ] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 16
- Requirements: 24, 25, 25a, 25b, 26
- Technical Decisions: 10
- Testing Strategy: 2, 4, 5
- Interview Ledger: L8, L11, L12, L43

## Blocked by
- #330
- #333
