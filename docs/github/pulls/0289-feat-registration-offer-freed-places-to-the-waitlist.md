# Pull request #289: feat(registration): offer freed places to the waitlist

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/waitlist-offers-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/289

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #248 (server). The app part (Accept and No thanks on my registration, the organizer's waitlist, the over-capacity line) comes next and closes #248.

## What

- **`planOffers` and `expireOffers`** (pure, `allocate.ts`):
  - when places are free, offer the first waiting group that fits, again while places remain, so several offers can be open at once;
  - a larger group skipped keeps its number;
  - nothing automatic after the deadline;
  - open offers hold their places.
- **`offerOnwardNow`** (its own transaction) runs after anything frees places: cancelling, editing to fewer people, saving settings (a higher capacity), No thanks, and an expiry. An offer is:
  - in the tally's `offers`;
  - on the registration as `offer`, which stays `waitlisted`;
  - in `offerQueue/{eventId}.nextExpiry`, server only.
  - It's emailed (`registrationOffer`, with the time in the event's zone) and pushed.
- **`respondToOffer`** (by slug, the contact or a linked adult):
  - **Accept**: the registration becomes `submitted`, its places move from held to used, membership is given and the confirmation is sent.
  - **No thanks**: the registration is cancelled (`declinedOffer`) and the places go onward at once.
  - A late answer gets `expired`; with nothing on offer, `noOffer`.
- **`manageOffer`** (`registrations.manage`):
  - **withdraw**: the group keeps its number, and nothing is offered at once;
  - **extend** by hours;
  - **offer by hand** to a waiting group that fits, after the deadline too; `noRoom` when it doesn't.
- **`onOffersScheduled`**, every 15 minutes: a late offer sends the group to the end of the queue, emails `registrationOfferExpired`, and offers the places onward.
- **`onTallyRecountScheduled`**, nightly at 03:00 Chicago: places are recounted from active people in submitted and pending registrations, offers for groups no longer waiting are dropped, and each correction is logged under the tally's `corrections`.
- **Lowering capacity** removes nobody, and nothing is offered while over.
- Every step is logged in the registration's `changes`. There are new email templates in English and Gujarati, and CLAUDE.md is updated.

## Tests

- `allocate.test.ts` (7 new): skips, several offers, held places, the deadline, no capacity, and expiry with an injected time.
- `offers.test.ts` (10):
  - a cancellation offering to the first group that fits, with the larger one keeping its number;
  - Accept;
  - No thanks offering onward, with two offers open;
  - expiry sending the group to the end and offering again;
  - a late Accept refused;
  - **Accept racing the expiry**: one outcome, and the tally matches the people counted;
  - withdraw, extend, offer by hand, `noRoom` and permissions;
  - the deadline;
  - a lower capacity;
  - the recount.
- Role matrix: no role reads or writes `offerQueue` or the tally's corrections.
- Acceptance **B-12** passes; it's recorded as PARTIAL until the app part, and walk-ins at the door come with check-in (Stage 5).
- `npm test`: 1,698 passed. The report is regenerated: 72 finished scenarios are green, and the same 11 planned gaps fail.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
