# Pull request #354: fix(money): let a refused Stripe account setup be tried again

- **State:** merged
- **Opened:** 2026-12-10 by sookoonspace
- **Closed:** 2026-12-10
- **Merged:** 2026-12-10
- **Branch:** `fix/stripe-onboarding-retry`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/354

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

On dev, Stripe refused to create an event's connected account because new platforms need "Accounts v1 support" switched on. After the owner switched it on, that event still failed: Stripe replays the first answer to an idempotency key for 24 hours, refusals included, and our key was the same on every try.

- `StripeGateway` now throws `StripeError` with Stripe's HTTP status.
- `startStripeOnboarding`: a 4xx on account creation (Stripe made nothing) counts `createRefusals` on `moneyAccount/current` and answers `stripeUnavailable`; the key is now `account-{project}-{eventId}-{createRefusals}`, so the next try is asked afresh. A 5xx or lost connection keeps the same key, since Stripe may have made the account.
- Docs: CLAUDE.md, the to-do list (platform account ticked; new decision on Accounts v1 vs v2 before #330 and live), What CrewPoint Can Do.
- Includes the GitHub mirror output for #353.

Deployed `startStripeOnboarding` to crewpoint-dev already so the stuck event could connect.

## Tests

- Two new cases in `functions/test/money/stripe.test.ts` (a refusal moves to a new key; a server error keeps it).
- `npm test`: 124 suites, 2,185 tests pass. `npm run build` clean.

Refs #329

🤖 Generated with [Claude Code](https://claude.com/claude-code)
