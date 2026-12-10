# Pull request #355: feat(money): make event Stripe accounts with Accounts v2

- **State:** merged
- **Opened:** 2026-12-10 by sookoonspace
- **Closed:** 2026-12-10
- **Merged:** 2026-12-10
- **Branch:** `feat/stripe-accounts-v2`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/355

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

The owner chose Stripe's Accounts v2 for event accounts (Dec 10). Stripe refuses `POST /v1/accounts` on new platforms unless "Accounts v1 support" is switched on, which live would otherwise need.

- `StripeGateway.createAccount` now calls `POST /v2/core/accounts` (JSON via `jsonBody`, `Stripe-Version: STRIPE_V2_API_VERSION`, same `Idempotency-Key`) with `dashboard: full`, `defaults.responsibilities` fees and losses collected by Stripe, and `configuration.merchant.capabilities.card_payments.requested`: the v2 form of today's Standard account. A new account is never Ready.
- `retrieveAccount` and `createAccountLink` stay on v1, which reads v2 accounts; v2 accounts still send v1 `account.updated` to the Snapshot destination for connected accounts, so `stripeWebhook` and the dashboard setup are unchanged. Accounts already connected keep working.
- `jsonBody` refuses any key naming an application fee, as `formEncode` does.
- Docs: CLAUDE.md, the to-do list (decision ticked), What CrewPoint Can Do. Includes the GitHub mirror for #354.

## Tests

- New gateway tests with a fake `fetch`: the v2 request (URL, headers, body), v1 retrieval and links, v2 refusals as `StripeError`, and the JSON application-fee guard.
- `npm test`: 124 suites, 2,189 tests pass; `npm run build` clean.

## After merge

Deploy `functions:startStripeOnboarding` to dev, turn Accounts v1 support off in the sandbox, connect a fresh test event to Ready.

Refs #329

🤖 Generated with [Claude Code](https://claude.com/claude-code)
