# Issue #329: Stage 2B: Stripe connection

- **State:** closed
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-09
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/329

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
The `PaymentGateway` seam with `StripeGateway` and `FakeGateway`, per-project secrets, Owner-only connect and disconnect through Stripe's onboarding link with Not connected, Verification pending and Ready on Fees and payments, and the verified webhook receiver with de-duplication and project and event tags.

## Required context
- Spec #321 Requirements 4–6, 50 (tags); Technical Decisions 1 (`moneyAccount`, `providerEvents`, metadata), 4, 5; L2, L3, L17, L23, L43.
- Follow the email transport seam (`functions/src/mail/transport.ts`): refuse under emulators and `demo-` projects.
- Secrets `STRIPE_SECRET_KEY` and `STRIPE_WEBHOOK_SECRET` in Secret Manager per project; adding them to dev needs the owner's Stripe platform account (to-do list) and the owner's approval; never print them.
- Connect Standard accounts, direct charges, no application fee.

## Acceptance criteria
- [x] Every Stripe call goes through `PaymentGateway`; `FakeGateway` records calls and can emit events; no test can reach Stripe.
- [x] `startStripeOnboarding` and `disconnectStripe` are Owner-only (refused for everyone else, roleMatrix); `moneyAccount/current` (money.read) holds the account ID and status, updated from `account.updated`.
- [x] Fees and payments shows Not connected, Verification pending or Ready with Connect and Disconnect for the Owner; an event without a Ready account offers only offline ways to pay; losing Ready turns "Payment needed to confirm" off and alerts the Owner and Finance.
- [x] The webhook verifies Stripe's signature (refusing bad ones), ignores events without this project's tag or for unknown events, and records each event in `providerEvents` in the same transaction as its effect; repeated and out-of-order events are safe.
- [x] No application fee is ever set.
- [x] Backend tests for permissions, signature refusal, duplicates, out-of-order events and foreign-project events; widget tests for the status states.
- [x] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 1, 15
- Requirements: 4, 5, 6, 50
- Technical Decisions: 1, 4, 5
- Testing Strategy: 2
- Interview Ledger: L2, L3, L17, L23, L43

## Blocked by
- #325

## Comments

### sookoonspace on 2026-12-09

Merged in #353 after green CI and the owner's go-ahead. Not deployed: startStripeOnboarding, disconnectStripe and stripeWebhook need STRIPE_SECRET_KEY and STRIPE_WEBHOOK_SECRET in the project first, which waits for the owner's Stripe platform account (to-do list).
