# Pull request #291: fix(registration): offer places when capacity rises anywhere

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `fix/offer-on-capacity-raise`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/291

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Fixes a waitlist bug found while testing on dev, and makes testing with many accounts easier.

## The bug

On dev, the test event's limit was 1, a family of 2 registered and went on the waitlist, then the limit was raised to 5 from **Event settings**. No offer was made: the registration stayed `waitlisted` with 0 places used, the account never became a member, and the event never reached its home screen.

Event settings saves `capacity` straight onto the event, and only `saveRegistrationSettings` (from #289) offered freed places onward.

## What

- **`onCapacityRaised`** (new trigger): whenever an event's `capacity` goes up or is removed, however it was changed (Event settings, Registration settings or the console), the freed places are offered to the waitlist at once (`capacityRaised`, then `offerOnwardNow`).
- **Nightly upkeep**: the 03:00 job now runs `nightlyUpkeep`, the recount and then `offerOnwardNow`, so any opening every other path missed is still offered by morning.
- **Plus-addresses on the dev allowed list**: outside prod, `name+anything@gmail.com` counts as listed when `name@gmail.com` is (`onAllowedList`). It reaches the same inbox, so only the listed inboxes are ever emailed, and testers can sign up as many people as they need. Prod sends to anyone, as before.
- `docs/ops/email.md` and CLAUDE.md are updated.

## Tests

- `offers.test.ts` (3 new):
  - `capacityRaised` (up, removed, down, the same, newly set);
  - dev's exact case through the trigger (limit 1, a family of 2 waitlisted, raised to 5): the family is offered the places, accepts, and becomes a member;
  - the nightly upkeep offering places another path missed.
- `send.test.ts` (2 new): plus-addresses of a listed address are allowed; other inboxes and other domains are not.
- `npm test`: 1,706 passed. `getEventPage`'s once-a-minute rate-limit test failed once in the full run and passes alone (its counting window can cross a minute boundary).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
