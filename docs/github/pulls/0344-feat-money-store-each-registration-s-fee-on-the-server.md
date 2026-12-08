# Pull request #344: feat(money): store each registration's fee on the server

- **State:** merged
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-08
- **Merged:** 2026-12-08
- **Branch:** `feat/fees-on-registrations`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/344

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #326 (Spec #321 Req 8, 9, 11, 12, 13, 14). This is PR 2a of the plan. 2b gives groups added by hand or imported their quiet "added by organizer" registration; PR 3 is the app side.

## What
- **Stored fees** (`functions/src/money/fees.ts`) go in `registrations/{id}/money/current.fee`, written in the same transaction by `submitRegistration`, `updateRegistration` and completion (`submitCompletion`).
  - A stored fee is the `Fee` plus `pricedAt` and `rules`, the group price and cap at the first pricing.
  - Nothing is written for an event without prices.
  - The fee reads Finance's `noFee` and `adjustments` from the money document, ready for #327.
- **Repricing on edit** (`repriceGroup`):
  - People already priced keep their line. If their age band changed, they're priced again at their own pricing date.
  - New people are priced at that day's rules (`clock.now()`).
  - Removed people's lines go, and the cap applies again.
  - Add-ons already chosen keep their price, and the first pricing's group price and cap are kept, so a later price change never changes a stored fee.
- **Rules:** only `money.read` reads a registration's money. The contact and `registrations.manage` alone can't; families get theirs through `getMyRegistration` later. No client writes. The role matrix covers it.
- **Amounts never go on the registration, group or people.** Waitlisted groups are priced too; they're asked to pay only once they have a place.
- **`getRegistrationForm`** adds:
  - `money`: currency, prices, ways to pay with Zelle and check details (card only when Stripe is Ready), donation, processing help, part payments, pay-by date and refund policy. Never the EIN or receipt prefix.
  - `fee`: the caller's own stored fee, or the completion's.
- **The public view** adds `price` (currency, prices, and categories with their ages) for the summary. Zelle and check details and anyone's money never appear there.
- **`quoteFee`** (new callable, exported) prices the form as Submit would, keeping stored lines when editing, and writes nothing. Review will use it in PR 3.
- **RSVP links:** a test checks the RSVP code never writes fees (Req 14).

## Checks
- `npm run build`; `npm test`: Test Suites 116 passed, Tests 2,016 passed.
- New: `functions/test/money/fees.test.ts` (8) and `registrationFees.test.ts` (15); the public view, role matrix and `appCallables` tests are updated.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
