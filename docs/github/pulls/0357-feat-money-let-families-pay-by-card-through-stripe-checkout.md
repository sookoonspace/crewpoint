# Pull request #357: feat(money): let families pay by card through Stripe Checkout

- **State:** merged
- **Opened:** 2026-12-10 by sookoonspace
- **Closed:** 2026-12-10
- **Merged:** 2026-12-10
- **Branch:** `feat/card-payments`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/357

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

Card payments for Stage 2B (Spec #321 Req 16, 16a, 17, 18, 19, 29a; TD 3, 4, 6; L9, L11, L39).

**Server** (`functions/src/money/checkout.ts`)
- `startCheckout` (contact or linked adult, by slug): a Stripe Checkout session on the event's connected account (`Stripe-Account`, direct charge, no application fee) for the Amount to pay or `amount` checked by `checkoutAmountProblem`; metadata `eventId`, `registrationId`, `project` on the session and payment; returns to `/e/:slug/registration?checkout=done` on web, `web/checkout-return.html` on phones.
- Reuse and replacement: the open page is `checkout` on the money document and `checkouts/{sessionId}` (server only); reused while amount and `itemsHash` match with time left, otherwise expired at Stripe and replaced (`paymentProcessing` if Stripe says it was already paid). Idempotency key per registration, page count, amount and items, so concurrent taps get one page.
- Webhook: `checkout.session.completed` (paid) records one ledger card payment, fee first, keyed by the page; `checkout.session.expired` closes the page and records nothing. Only pages CrewPoint opened, on the account it opened them on.
- `getMyRegistration` money adds `cardOffered` and `checkout`; submit returns `amountToPay`; confirmations use `registrationConfirmationPay` (Pay now button, no amounts) when card is Ready and money is due.
- Rules: `checkouts` server only (role matrix); ledger source test allows `money/checkout.ts`.

**App**
- `IPaymentService` / `paymentServiceProvider` (same tab on web, in-app browser on phones, `closeInAppWebView`), `FakePaymentService`.
- `PayCard` on My registration and the result after Submit: Pay $X now, Pay another amount (`PayAmountSheet`, `payAmountProblem`), offline, busy, inline failure with Try again, card not available, Payment processing… and Still waiting… after 5 minutes.
- My registration reloads on returning to the foreground and every 15 s while a page is open, then closes the in-app browser.
- English and Gujarati strings; Gujarati review sheet regenerated (1,194 items).

**Docs:** CLAUDE.md, function registry, What CrewPoint Can Do, to-do list (owner: add the two checkout events to the Stripe destination), scenarios C-17 and C-18 PASS and finished, report regenerated. Includes the GitHub mirror for #356.

## Tests
- `functions/test/money/checkout.test.ts` (20): amounts, page reuse and replacement, items changed, expiry, concurrent taps, refusals, paid/duplicate/unpaid/expired events, other project/page/account ignored, part then rest, My registration fields, confirmation templates.
- Acceptance C-17 and C-18 (`functions/test_acceptance/money.test.ts`).
- `test/journeys/card_payment_journey_test.dart` (14): register and pay and see Paid; part then the rest; every Pay state; polling and closing the browser; waitlisted not asked; 320 px, 200%, dark, Gujarati; Pay on the result.
- `flutter analyze` clean, `custom_lint` clean, `flutter test` 2,206 pass; functions build clean, `npm test` 125 suites / 2,211 pass; naming guardrail and cspell pass.

## Before testing on dev
The owner adds `checkout.session.completed` and `checkout.session.expired` to the Stripe Snapshot destination (to-do list). Deploy order: rules, functions (`startCheckout`, `stripeWebhook` and the confirmation senders), then Hosting.

Closes #330

🤖 Generated with [Claude Code](https://claude.com/claude-code)
