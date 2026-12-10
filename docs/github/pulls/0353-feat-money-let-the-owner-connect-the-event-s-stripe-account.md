# Pull request #353: feat(money): let the Owner connect the event's Stripe account

- **State:** merged
- **Opened:** 2026-12-09 by sookoonspace
- **Closed:** 2026-12-09
- **Merged:** 2026-12-09
- **Branch:** `feat/329-stripe-connection`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/353

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #329.

## What it does
- **`PaymentGateway`** (`functions/src/money/gateway.ts`) is the only way the server talks to Stripe.
  - `StripeGateway` calls Stripe's HTTP API with `fetch`, pinned to one API version. It refuses any parameter that names an application fee.
  - `RefusingGateway` is used under the emulators and `demo-` projects, as the email transport does.
  - `FakeGateway` is used in tests.
  - The secrets `STRIPE_SECRET_KEY` and `STRIPE_WEBHOOK_SECRET` are set per project in Secret Manager.
- **`startStripeOnboarding` and `disconnectStripe`** need `event.transfer`, which only the Owner holds.
  - Connecting makes a Standard account tagged with the event and the project the first time, then retrieves it after that. It returns Stripe's onboarding link back to Fees and payments, or `null` when the account is already Ready.
  - Disconnecting stops CrewPoint using the account and changes nothing in Stripe.
  - `moneyAccount/current` holds the account ID and status. It can be read with money.read and only the server writes it.
- **Losing Ready** (from Stripe or a disconnect) turns "Payment needed to confirm" off, logs it, and emails the `stripeNotReady` alert, in English and Gujarati, to the Owner and everyone with money.record.
- **`stripeWebhook`:**
  - It checks Stripe's signature and answers 400 when it's wrong or missing.
  - It ignores events not tagged with this project, events for unknown events, and accounts the event no longer uses.
  - It records each applied event in top-level `providerEvents` in the same transaction as its effect. Repeats come back as `duplicate`, and events older than the last one applied as `stale`.
  - It handles `account.updated` and `account.application.deauthorized`. Payment events join it in #330.
- **Fees and payments:**
  - The Stripe card shows Not connected, Verification pending or Ready, each with its own icon and colour.
  - The Owner gets Connect (or Continue Stripe setup), which opens Stripe's page, and Disconnect, which asks first. Everyone else is told that only the Owner connects.
  - Card shows "Not available yet" until the account is Ready, and "Payment needed to confirm" can be turned on only while it's Ready.
- **Rules:** `moneyAccount` can be read with money.read and no client writes it. Clients can't touch `providerEvents`. A collection-group field override covers `moneyAccount.accountId`.

## Tests
- `npm test`: 124 suites, 2183 tests pass.
  - New: `stripe.test.ts` (13). It covers the refusing gateway, the application-fee guard, signatures, Owner-only permissions, currency, connect and retrieve, disconnect with alerts, bad signatures, duplicates, out-of-order events, other projects' events, unknown events, a disconnected account and deauthorization.
  - Role matrix rows cover `moneyAccount` and `providerEvents`.
- `flutter analyze` and `dart run custom_lint` are clean. `flutter test`: 2,190 pass.
  - New: 6 journeys covering the Owner connecting, Ready with Disconnect, pending blocking the toggle, Finance seeing the status, a refusal, and 320 px at 200% text in dark mode and Gujarati.
- cspell passes and every finished acceptance scenario is green.

## Deploy
Deploying needs the owner's Stripe platform account first. These three functions can't be deployed until both secrets exist in the project, and a Connect webhook endpoint must be set up in Stripe; the to-do list has the steps. Rules and indexes can go to dev on their own.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
