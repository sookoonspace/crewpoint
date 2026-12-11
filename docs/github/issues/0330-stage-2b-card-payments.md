# Issue #330: Stage 2B: Card payments

- **State:** closed
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-10
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/330

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
Paying by card, Apple Pay or Google Pay through hosted Stripe Checkout: `startCheckout` with reuse and replacement, `IPaymentService` in the app, Pay on the submit result, My registration and emails, part payments with the minimum, the Pay states, the phone return page and foreground refresh, and recording a payment once when Stripe confirms it.

## Required context
- Spec #321 Requirements 16, 16a, 17, 18, 19, 29a; Technical Decisions 3, 4, 6; L9, L11, L39, L43.
- `IUrlLauncher` and `url_launcher` (`closeInAppWebView`); `IConnectivity`; `appLifecycleSourceProvider` for the foreground refresh.
- Email Pay buttons use the button-paragraph convention and link to CrewPoint, never Stripe.

## Acceptance criteria
- [x] `startCheckout` (contact or linked adult) creates a Checkout session on the connected account with `eventId`, `registrationId` and `project` metadata for the Amount to pay or another amount at or above the minimum (the whole remainder always allowed); an open page is reused only while amount and items are unchanged, otherwise expired at Stripe and replaced; 24-hour expiry (30 minutes for holds, #335); concurrent taps create one page.
- [x] `checkout.session.completed` records one ledger payment (fee first), whatever the number of taps or repeated events; a declined or abandoned payment records nothing and sends nothing; `checkout.session.expired` closes the page.
- [x] `IPaymentService` (`paymentServiceProvider`, `FakePaymentService`) opens the page in the browser on web and an in-app browser on phones.
- [x] Web returns to `/e/:eventSlug/registration?checkout=done`; phones return to a server page "Payment received. Return to CrewPoint."; the app closes the in-app browser where allowed and reloads My registration on returning to the foreground.
- [x] Pay appears on the submit result, My registration ("Pay $300 now", "Pay another amount") and as a button in confirmation and reminder emails that opens CrewPoint.
- [x] Pay states of Requirement 16a: offline message, busy while opening, inline failure with Try again, card unavailable when Stripe is not Ready, and the 5-minute "Still waiting…" line.
- [x] Backend tests for reuse and replacement, concurrent taps, duplicate events and amounts; widget tests for every Pay state; robot journeys: register and pay by card (fake service) and see Paid; pay part, then the rest; acceptance tests C-17 and C-18 named by ID.
- [x] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 5
- Requirements: 16, 16a, 17, 18, 19, 29a
- Technical Decisions: 3, 4, 6
- Testing Strategy: 2, 4, 5, 6
- Interview Ledger: L9, L11, L39, L43

## Blocked by
- #327
- #329
