# Issue #321: Stage 2B: Money

- **State:** open
- **Opened:** 2026-12-08 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/321

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Problem

Registration (Stage 2A) lets groups sign up, but organizers cannot charge for it. The convention (Jul 16–19, 2027, about 350–400 people) opens registration in February 2027 and needs $150 per adult, Zelle, checks, cash, pay at check-in, refunds, receipts a nonprofit can issue, and a donation box. Today that would mean a separate tool and hand reconciliation. CrewPoint must take fees and donations itself, pay each organizer directly without Sookoon ever holding money, and keep a record that cannot be altered from the app, in English and Gujarati. [L42]

## Proposed Outcome

Phase 2B-1, ready before registration opens in February 2027:

- An organizer connects their own Stripe account, sets prices, ways to pay, a refund policy, a donation box and receipt details.
- A group sees its fee while registering, pays by card, Apple Pay or Google Pay, or reports Zelle or a check, and gets numbered receipts by email with a PDF, in its language.
- Finance confirms reported payments, records cash and door payments, adjusts fees, issues refunds, hears about chargebacks, and sees every total and every group's status on a Money screen with CSV and PDF exports.
- Every payment and refund is written only by the server, once, from a verified provider event or a permitted person's action; a nightly check compares CrewPoint with Stripe.

Phase 2B-2 follows after February (see Out of Scope). [L20]

## User Stories

1. As an organizer, I connect my organization's own Stripe account so registration money goes straight to our bank and never through Sookoon. [L2, L3]
2. As an organizer, I set prices by age band, per group, with a cap, early-bird dates and paid session add-ons, and families see them before and during registration. [L6, L27]
3. As an organizer, I choose which ways to pay are offered, whether payment is needed to hold a place, a pay-by date, a minimum part-payment, a refund policy and my receipt details. [L8, L9, L15, L22, L28, L31]
4. As a family contact, I see the fee for each person as I fill in the form, and the total with any donation on Review. [L13, L27]
5. As a family contact, I pay the full balance or part of it by card, Apple Pay or Google Pay from the result screen, My registration or an email. [L9, L39]
6. As a family contact, I report that I sent Zelle or mailed a check, and see it as Pending until the committee confirms it. [L10]
7. As a family contact, I add an optional donation, change it while unpaid, or give more later. [L13]
8. As a family contact, I get a numbered receipt in my language by email with a PDF for every payment and refund, separating fee and donation. [L14, L21, L22, L41]
9. As a family contact, I get reminders while I owe money, and they stop when I pay, report a payment or chose to pay at check-in. [L18]
10. As a family contact, when I cancel I see what the refund policy gives me. [L15]
11. As Finance, I confirm or reject Zelle and check reports, record cash and door payments, adjust one group's fee with a reason, and mark a group "No fee". [L10, L17, L25, L37]
12. As Finance, I issue full or part refunds, by card through Stripe or recorded for other methods. [L16]
13. As Finance, I see totals, every group's payment status, overdue groups and refunds due, and export them as CSV and PDF. [L19, L28, L33]
14. As Finance, I am told at once about chargebacks, reconciliation differences and refund requests, and get one daily summary. [L16, L19, L34]
15. As the Owner, I alone connect or disconnect the event's Stripe account. [L17]
16. As an organizer of an event that needs payment to hold a place, a group's place is kept only while its payment finishes, and waitlist offers wait for payment. [L8, L11, L12]

## Requirements

### Words and statuses

1. The glossary terms are Fee (what a registration owes), Payment (money received toward a fee, by any method), Refund (money returned), Balance due (fee minus payments plus refunds), Donation (a contribution given with a registration, kept apart from its fee) and Expense (an organizer's own shared cost, never a fee or payment). The label key `charge` becomes `fee` (defaults "Fee"/"Fees", Gujarati ફી, added to the review sheet); events may rename it. [L1, L5]
2. Each registration has a payment status shown with an icon and colour together: **Unpaid**, **Pending** (a reported Zelle or check not yet confirmed), **Partly paid**, **Paid**, **Refunded**, **Disputed**, plus **No fee** for a group Finance marked so. "Refund due" is a separate flag when payments exceed the fee. [L1, L7, L37]
3. All amounts are whole cents in the event's currency. Families abroad are charged in the event's currency. [L20]

### Stripe connection

4. Money goes through Stripe Connect with Standard accounts and direct charges on the organizer's connected account. CrewPoint takes no platform or application fee. Sookoon's platform account never holds organizer money. [L2, L3]
5. Only the Owner connects or disconnects the event's Stripe account, from Fees and payments, through Stripe's onboarding link. The screen shows Not connected, Verification pending or Ready. An event without a ready account offers only the offline ways to pay. [L3, L17, L31]
6. Dev and staging use Stripe test mode with test cards only; live mode exists only on prod. Platform secret keys and the webhook signing secret are server secrets per project and never reach the app. [L23]

### Prices and fees

7. Price rules per event: a price per person by category (age band, age on the event's first day as today); an optional flat price per group; an optional cap per group; optional date tiers (for example early-bird until a date); and optional paid add-ons per person for sign-up sessions. Promo codes, installments and tax lines are not in 2B-1. [L6]
8. The server works out a group's fee when it submits, by the pure pricing rules, and stores the fee with its lines (per person and category, group price, cap applied, add-ons, adjustments) on the registration. Clients never write fees. [L7]
9. Later price changes do not change existing registrations unless Finance chooses "Apply new prices" for chosen groups. A person added later is priced at the rules in force that day; a person removed lowers the fee; when payments exceed the new fee, "Refund due" appears for Finance and nothing is refunded automatically. [L7]
10. Finance can adjust one group's fee by an amount with a reason, and mark a group "No fee"; both are logged in the change log. "No fee" groups never get reminders. [L6, L37]
11. Every group in an event with prices gets its fee worked out the same way however it arrived: registered, added by hand, imported, completed by link, or walked in at the door. [L37]
12. The public event page shows a short price summary in both languages (for example "$150 per adult (18+), children free; early-bird until Mar 1") and never shows how many have paid. [L27]
13. The form shows a running "Fee so far" as people are added, worked out on the device from the same rules as the server, both tested against shared examples. Review shows the server's fee, which wins if they differ. [L27]
14. Personal RSVP links carry no fee and no donation in 2B-1. [L29]

### Ways to pay

15. An event turns each way to pay on or off: card (with Apple Pay and Google Pay), Zelle, check, cash, and pay at check-in. Templates set sensible defaults (Convention: card, Zelle, check, pay at check-in) and never set prices. [L31]
16. **Card:** Pay appears on the submit result, on My registration ("Pay $300 now") and as a button in confirmation and reminder emails. It opens Stripe Checkout (hosted) in the browser on web and an in-app browser on phones, then returns to My registration, which shows "Payment processing…" until the payment is confirmed. [L9]
17. The family pays the full balance by default, or "Pay another amount" when the event allows part payments, at or above the event's minimum (default $50; on for the convention). [L9]
18. A payment page is reused only while its amount and items are unchanged; any change (another amount, a donation, people added or removed) expires the open page at Stripe and opens a new one. A page lasts 30 minutes when "Payment needed to confirm" is on, otherwise 24 hours. Email Pay buttons open CrewPoint, which reuses or creates the page, never a Stripe address directly. [L39]
19. A declined or abandoned card payment records nothing: no payment, receipt or email; Pay stays available. Only payments the provider confirms are recorded, each exactly once, whatever the number of taps or repeated provider events. [L11]
20. **Zelle and checks:** the organizer enters the Zelle email or phone and name, and the check payee and mailing address, shown to families in English and Gujarati with Copy buttons (no bank deep link). "I paid by Zelle" (amount, date, optional sender name) and "I'm mailing a check" (number) create a Pending report. [L10]
21. Finance confirms a report with the amount actually received, which may differ from the amount reported or owed, or rejects it with a reason; a rejection emails the family and the group returns to unpaid. Pending money is shown separately, pauses reminders and never counts as paid. [L10]
22. **Cash and door payments** are recorded only by people with money.record (and, from Stage 5, money.dueAtDoor at check-in), with method and reference. In 2B-1 desk payments go through Finance from the Money screen by searching the group's name. [L10, L25]
23. **Pay at check-in:** a group may choose it where the event allows; it is never overdue and gets no unpaid reminders; the final-week message shows only "Balance due at check-in: $N". [L8, L18, L28]

### Holding places and offers

24. "Payment needed to confirm" is a per-event setting, off by default. When off, registering holds the place as today and the fee is due afterwards. [L8]
25. When on, submitting holds the places for 30 minutes while the card payment finishes; a confirmed payment confirms the registration (submitted, or pending with review on); otherwise the places are released, the registration returns to a saved draft and the contact gets "Your place wasn't kept". [L8, L11]
26. Waitlisted groups are never asked to pay until they have a place. When payment is needed, Accept on an offer opens the payment page; the offer keeps its expiry; the place is confirmed only when payment is confirmed; a payment confirmed after the offer expired is refunded automatically, the only automatic refund. [L12]

### Donations

27. An event may turn on a Donation step before Review, with its own heading and note in English and Gujarati and suggested amounts (for example $25, $51, $101, $251), "Other amount" and "No, thank you", which is the default; nothing is pre-selected. [L13]
28. An event may turn on an optional, never pre-ticked "Add $X to help cover processing fees" box on Review; it is a donation line ("Help with processing fees"). No fee ever depends on the payment method. [L4]
29. Review shows fee, donation and total ("Fee $300 · Donation $51 · Total $351"); one payment covers both. Families can change or remove an unpaid donation, or donate more later from My registration. With Zelle or check, Finance records the split when confirming. [L13]
30. A payment goes to the fee first and the donation last. [L40]

### Refunds, cancellations and disputes

31. The refund policy is a setting of dated percentages of the fee (for example 100% until Jun 1, 50% until Jul 1, 0% after) and whether the card fee is kept; it shows on Review and on receipts in both languages. [L15]
32. When a family cancels, My registration shows the refund their policy gives and a refund request reaches Finance. When the committee cancels a paid registration, the suggestion is a full refund. Donations are not refunded on cancellation unless Finance chooses. [L15, L35]
33. Finance issues every refund from the group's registration page, full or part. Card refunds go through Stripe to the original card; Zelle, check and cash refunds are paid outside CrewPoint and recorded with method and reference. Each refund emails a numbered refund receipt, writes the change log and updates the balance. Refunds come off the fee portion unless Finance targets the donation. [L16, L40]
34. A chargeback alerts Finance at once by email and push, marks the group Disputed and returns the disputed amount to owing; a won dispute restores it. Responding happens in the organizer's Stripe dashboard. [L16]
35. Cancelling an event that has payments lists every group's refund due for Finance; "Refund everyone" is 2B-2. [L36]
36. Merging duplicates moves all payments, refunds and donations to the kept registration, works its fee out again for the merged people, shows Refund due on overpayment, and logs what moved; nothing is charged or refunded automatically. [L26]

### Receipts

37. Every confirmed payment and every refund gets a receipt numbered uniquely within the event with an organizer-set prefix (for example DGC-2027-0042), emailed to the contact with a PDF attached and downloadable from My registration. [L21, L22]
38. A receipt shows: the organizer's legal name and address and, when entered, EIN; the receipt number and date; the group and contact names; the fee lines by person and age band; the donation line; the payment method and reference (for example "Check #1043"); the amount paid and balance still due; and the refund policy in one line. [L22]
39. Fee and donation are always separate lines. For an organizer marked 501(c)(3), the donation line carries the organization's legal name, EIN, date and the statement that no goods or services were provided in exchange for the donation amount; the fee line says it is a registration fee and not tax-deductible. [L14, L41]
40. Receipts are in the group's language; a Gujarati receipt keeps the English tax wording beside the Gujarati; amounts and numbers are identical in both. PDFs render Gujarati correctly (conjuncts such as ક્ષ and શ્ર, and દેરોદ). [L21, L41]

### Reminders and alerts

41. Unpaid-balance reminders go by email (and push for app users) to the contact in their language 7 days after registering, then every 14 days, and once 14 days before the event; they stop while paid, pending, "No fee" or pay at check-in. A rise in the balance or a partial payment restarts them for the new amount. Finance can "Send reminders now". [L18, L37]
42. An optional "Pay by" date shows on My registration, receipts and reminders; after it nothing happens automatically and unpaid groups appear under "Overdue". [L28]
43. Finance (everyone with money.record) gets immediately, by email and push: chargebacks, reconciliation differences, and refund requests from cancellations. Once a day: new Zelle and check reports to confirm, payments received that day and donations; each person can mute the daily summary. [L34]

### Screens

44. Event settings gains **Fees and payments** (`event.manage` to open; changes need money.refund; Stripe connection Owner-only): Stripe status and Connect; prices; ways to pay with Zelle and check details; processing-fee help box; "Payment needed to confirm", pay-by date, part payments and minimum; donation box; refund policy; receipt details (legal name, address, EIN, 501(c)(3) yes/no, receipt prefix). [L31]
45. **My registration** gains a Payments section: fee by person ("Amit (Adult) $150 · Riya (Child) $0"), donation and total, each payment with method, date and status (Paid, Pending, Rejected with its reason), refunds, the balance due in large type with its status icon and colour, and Pay, I paid by Zelle, I'm mailing a check, Download receipt, and the refund policy line. [L32]
46. **People** shows each group's payment status with an icon on its row and gains a Payment filter (money.read). A group's **registration page** gains a Money section: the breakdown, Confirm or Reject on pending reports, Record payment, Adjust fee, No fee, Refund and the money history. The **Registration summary** gains a money line ("$2,550 billed · $1,650 paid · $300 pending · $600 outstanding") opening the Money screen. [L33]
47. A **Money** screen (money.read) shows totals (fees billed, paid, pending, outstanding, refunded, donations, card fees: gross and net), Overdue and Refund due lists, reconciliation differences, and every group with its payment status, filterable, opening its registration page; it exports every payment and refund and each group's balance as CSV and as PDF reports. [L19, L28]
48. Donation amounts and all money are visible only with money.read (and a family's own on My registration); never to other families. [L14]

### Records and reconciliation

49. Payments, refunds, adjustments and dispute changes are an append-only money record written only by the server, from a verified provider event or a permitted person's callable, each with an idempotency key so retries, double taps and repeated provider events never record twice. Balances and totals are derived from it. [L11, L19]
50. A nightly check compares each connected account's Stripe activity with CrewPoint's record; any difference emails Finance and stays listed on the Money screen until resolved. [L19]
51. Money records are kept for 7 years even after an account is deleted; the person's name on them is replaced by the receipt number, keeping amounts, dates and methods. The privacy policy gains a line for the lawyer to confirm. [L30]

### Readiness

52. The convention's nonprofit connects its Stripe account on prod by January 15, 2027, and one real $1 payment and refund on prod succeeds before registration opens; both are owner items on the to-do list. [L24]
53. Every new screen meets the quality floor: 48 px tap targets, 320 px width at 200% text, dark mode, status with icon and colour, a `domain.feature.action` key on every interactive widget, and English and Gujarati strings through ARB. [L42]

## Technical Decisions

1. **Data model** (camelCase, under `events/{eventId}`, written only by the server unless stated) [L42]:
   - `settings.money` on the event: `prices` (`byCategory`, `perGroup`, `groupCap`, `tiers` with `until` dates in milliseconds, `addOns` by session ID), `methods` (`card`, `zelle` with `to` and `name`, `check` with `payee` and `address`, `cash`, `atCheckIn`), `processingHelp`, `paymentToConfirm`, `payBy`, `partPayments` with `minimum`, `donation` (`on`, `heading` and `note` as `{en, gu?}`, `suggested`), `refundPolicy` (dated percentages, `keepCardFee`), `receipt` (`legalName`, `address`, `ein`, `charity501c3`, `prefix`). Saved only by a `saveMoneySettings` callable (money.refund), logged to `settingsLog`.
   - `moneyAccount/current`: the Stripe account ID and status, written by onboarding and `account.updated`; readable with money.read.
   - On `registrations/{id}`: `fee` (`lines`, `groupPrice`, `capApplied`, `addOns`, `adjustments`, `total`, `pricedAt`), `donation` (`pledged`), `money` (`paid`, `pending`, `refunded`, `balanceDue`, `status`, `refundDue`, `overdue`, `noFee`, `atCheckIn`), mirrored as `paymentStatus` onto the group for People's filter; rules lock all of them.
   - `ledger/{entryId}`: append-only entries (`kind`: payment, refund, adjustment, transfer, disputeOpened, disputeWon, disputeLost; `method`; `amount` in cents; `feePart`, `donationPart`; `registrationId`; `reference`; `by`; `at`; `idempotencyKey`; provider IDs). No update or delete, even by the server's own code paths.
   - `paymentReports/{id}`: Zelle and check reports (`pending`, `confirmed`, `rejected` with reason), the only family-created money input, through a callable.
   - `checkouts/{id}`: open payment pages (`registrationId`, `amount`, `itemsHash`, provider session ID, `expiresAt`, `status`).
   - `receipts/{number}` with the PDF in Storage at `events/{eventId}/receipts/{number}.pdf` (readable by the group's contact and linked adults and money.read).
   - `moneyTally/current`: totals and `nextReceipt`, updated in the same transaction as each ledger entry; `moneyChecks/{date}` for reconciliation results.
   - Top-level `providerEvents/{providerEventId}` records each processed Stripe event for de-duplication.
2. **Pure rules, twice:** `functions/src/money/pricing.ts` and `lib/app/features/money/domain/pricing.dart` work out fees from settings and people; both run `functions/test/fixtures/pricing_cases.json`, as `attends()` does. Allocation (fee first, donation last), balance and status derivation and the refund-policy calculation are pure functions with their own shared cases. [L6, L27, L40]
3. **Callables** (each exported from `functions/src/index.ts`, checked by `requirePermission` or group ownership, joining `roleMatrix.test.ts`): `saveMoneySettings`, `startStripeOnboarding`, `disconnectStripe` (Owner), `startCheckout` (contact or linked adult; reuses or replaces the page per Requirement 18), `reportPayment`, `confirmPaymentReport`, `rejectPaymentReport`, `recordPayment`, `adjustFee`, `setNoFee`, `applyNewPrices`, `issueRefund`, `getMoneySummary`, `exportMoney`, `sendBalanceReminders`, `getReceipt`. Submit, update, cancel, offer, completion and merge paths call the pricing and money helpers on the server. [L17]
4. **Webhook:** an HTTPS function receives Connect events, verifies Stripe's signature with the webhook secret, records the event ID in `providerEvents` in the same transaction as its effect, and handles `checkout.session.completed`, `checkout.session.expired`, `charge.refunded`, `charge.dispute.created`, `charge.dispute.closed` and `account.updated`. Out-of-order and repeated events are safe. [L11, L16, L39]
5. **Stripe gateway seam:** every Stripe call on the server goes through one `PaymentGateway` interface (`StripeGateway` in production, `FakeGateway` in tests); secrets `STRIPE_SECRET_KEY` and `STRIPE_WEBHOOK_SECRET` per project in Secret Manager. Under emulators and `demo-` projects the gateway refuses, as the email transport does. [L23, L38]
6. **App seam:** `IPaymentService` (`paymentServiceProvider`) opens a payment page URL in the browser or an in-app browser and reports return; `FakePaymentService` records opened pages. Callables go through `MemberCalls`, with `FakeMemberCalls` extended. A new `features/money/` follows the data, domain, application, presentation split. [L38]
7. **PDFs on the server:** receipts and finance reports are HTML templates rendered to PDF by a headless browser in a dedicated function with enough memory, with Noto Sans Gujarati bundled. A shaping check (ક્ષ, શ્ર, દેરોદ on the owner's phone) gates the work built on it. The app's existing PDF exports keep their current builder until Stage 3. [L21]
8. **Email:** new templates in both language files through the existing outbox: `paymentReceipt`, `refundReceipt`, `paymentReportRejected`, `balanceReminder`, `placeNotKept`, `lateOfferRefunded`, and Finance's `financeAlert` and `financeDailySummary`; attachments carry the PDF. Pay buttons use the existing button-paragraph convention and link to CrewPoint. [L18, L34, L39]
9. **Scheduled work:** daily reminders, the daily Finance summary, the nightly reconciliation (after the 03:00 tally recount) and the 30-minute hold release, with an injected clock in their pure parts. [L8, L18, L19, L34]
10. **Holding status:** with "Payment needed to confirm", a new registration status `awaitingPayment` holds places in `registrationTally/current` with an expiry, moving to `submitted` (or `pending` with review) on payment, or back to `draft` on expiry; counts treat it as not confirmed. [L8, L25]
11. **Account deletion:** `deleteUserAccount` keeps ledger, receipts and reports, replacing names with receipt numbers; the retention period is a constant (7 years) for a later purge. [L30]

## Testing Strategy

1. **TDD for pure logic**, one failing test at a time, no Flutter or Firebase imports: pricing (categories, group price, cap, tiers by date, add-ons, adjustments, no fee, added and removed people), allocation fee-first, balance and status derivation, refund-policy amounts, receipt numbering and the reminder schedule; shared fixtures run on both sides where both sides compute. [L6, L18, L27, L40]
2. **Backend tests** (Jest on `demo-crewpoint` emulators, gateway faked): every callable's success and refusal paths; rules for every new path and the role matrix; webhook signature refusal; duplicated, out-of-order and late provider events; concurrent `startCheckout` taps; offer acceptance racing its expiry with payment needed; hold release; merge moving money; account deletion anonymising records; email outbox entries in both languages; no real Stripe call possible (N-00). [L11, L12, L26, L30, L38]
3. **PDF tests:** receipt HTML rendered for English and Gujarati fixtures and checked for the required lines; the shaping check is manual. [L21]
4. **Widget tests** for Fees and payments, the form's running total and Donation step, Review totals, My registration's Payments section, the Zelle and check sheets, the Money screen and the group Money section, at 320 px with 200% text and in dark mode, in English and Gujarati. [L42]
5. **Robot journeys** (extending `RegistrationRobot` and the harnesses, `domain.feature.action` keys): a family registers with a donation and pays by card (fake service) and sees Paid with a receipt; a family reports Zelle and Finance confirms it; a family pays part, then the rest; Finance refunds a cancelled family; a held place expires with payment needed. [L38]
6. **Acceptance suite:** C-01 to C-20, Z-06 and GAP-WED-15 get tests named by ID; `scenarios.json` and `finished_scenarios.json` updated and the v4 report regenerated. [L38]
7. **Manual checks** on dev in Stripe test mode with Stripe's CLI forwarding events, then on a real-device checklist: card in iPhone Safari and in the iPhone app, Apple Pay, Google Pay on Android, a declined card, a refund, a Gujarati receipt PDF on a phone; then the nonprofit's onboarding and the $1 live payment and refund. [L23, L24, L38]

## Out of Scope

- 2B-2: promo codes, installment plans, tax lines, ACH bank debit, importing payment status from another tool (X-04), a platform fee, fees on personal RSVP links, "Refund everyone". [L20, L29, L36]
- The check-in volunteer's desk view (money.dueAtDoor), which comes with Stage 5 check-in. [L25]
- Contributions beyond the registration donation: sponsorship tiers, pledges, goals and public recognition (Stage 2C); the raffle.
- Moving the app's existing task and budget PDF exports to the new renderer (Stage 3). [L21]
- Any card surcharge or method-dependent fee. [L4]

## Open Questions

- The convention's actual prices, ways to pay, refund policy, pay-by date, donation suggestions, legal name, EIN and receipt prefix are owner inputs (D7, D10), entered as settings.
- The privacy policy's retention line for payment records needs the lawyer's confirmation. [L30]

## Follow-Ups

- Add to the to-do list: Sookoon LLC creates its Stripe platform account and enables Connect; the nonprofit connects by Jan 15, 2027; the $1 live payment and refund; the convention's money settings; the privacy policy line. [L23, L24, L30]
- Add ફી to the Gujarati review sheet and spelling list. [L5]
- Update `ai_specs/event-platform-plan.md` Stage 2B (PDF receipts now in 2B-1, X-04 to 2B-2, Gujarati PDF fix pulled forward for receipts) and CLAUDE.md's Architecture as Work Items land.

## Notes

- Costs checked Dec 7, 2026 (Stripe US): cards and wallets 2.9% + 30¢; international cards +1.5%; currency conversion +1% when Stripe converts; ACH 0.8% capped at $5; refunds return no processing fee; disputes $15. Standard Connect accounts with Stripe billing them directly cost the platform nothing. The nonprofit discount applies only when at least 80% of volume is tax-deductible donations.
- Apple's guideline 3.1.3(e) requires payment methods other than in-app purchase for services used outside the app, so Stripe Checkout is allowed and no store commission applies.
- The owner's brief that started this interview asked for an immutable ledger, reconciliation, bilingual receipts, and a sandbox gate; those are Requirements 49–50, 37–40 and Testing Strategy 2 and 7.

## Interview Ledger

<details>
<summary>Show Interview Ledger</summary>

## Records

### L1

Status: current

Question: What are the money words, and how do they differ from shared spending?

Recommended Answer:
- Fee: what a registration owes. Payment: money received toward a fee, by any method. Refund: money returned. Balance due: fee minus payments plus refunds.
- Payment statuses shown to families and the committee: Unpaid, Pending, Partly paid, Paid, Refunded, Disputed.
- "Expense" and "settle up" stay for organizers' shared spending only.

Answer: Go with the recommendation.

Decision: Use Fee, Payment, Refund, Balance due and the six payment statuses; Expense means only organizers' shared costs.

### L2

Status: current

Question: Does CrewPoint charge anything (D5)?

Recommended Answer: No CrewPoint fee on any event for now. Sookoon never takes a cut; a platform fee can come later as a setting.

Answer: No.

Decision: No platform fee. Stripe bills each organizer directly.

Negative Requirements:
- No application fee on any charge in 2B-1.

### L3

Status: current

Question: Payment provider and account type (D6)?

Recommended Answer: Stripe Connect with Standard accounts (the organizer owns the account) and direct charges. The convention's nonprofit opens its own Stripe account through CrewPoint's link; Claude cannot enter bank or tax details. Events without Stripe still take Zelle, check and cash.

Answer: Stripe Connect with Standard.

Decision: Stripe Connect, Standard accounts, direct charges on the connected account. KYC, chargebacks, refunds and 1099-K belong to the organizer's account; Sookoon never holds money.

### L4

Status: current

Question: Who pays the card processing fee (C-20)?

Recommended Answer: The organizer absorbs it by default; an event may add a flat, disclosed card fee on card payments only.

Answer: Go with the recommendation; later revised by the owner's follow-up.

Answer History:
- Initial answer: organizer absorbs by default, with an optional flat card-only fee.
- Revised answer (owner's follow-up point 1): a card-only fee runs into card-network surcharge rules (no surcharge on debit or prepaid, a 3% cap, some states ban it), and Stripe Checkout cannot strip it for a debit card.
- Final answer: the organizer absorbs card fees; an event may turn on an optional, never pre-ticked "Add $X to help cover processing fees" box, recorded and receipted as a donation.

Decision: No card surcharge of any kind. Optional processing-fee help is a voluntary donation line.

Negative Requirements:
- Never add a mandatory fee that depends on the payment method.

### L5

Status: current

Question: Fee or the existing glossary word Charge?

Recommended Answer: Rename the concept to Fee everywhere: glossary, code word, default label "Fee / Fees", Gujarati ફી (added to the review sheet). Events can still rename it. "Charge" then means only the card transaction at Stripe.

Answer: Fee.

Decision: The label key `charge` becomes `fee` with defaults "Fee"/"Fees" and Gujarati ફી; GLOSSARY.md updated.

### L6

Status: current

Question: Which price rules must work in February (2B-1)?

Recommended Answer:
- Price per person by age band (category), age on the event's first day.
- Optional flat price per group; optional cap per group; optional date tiers (early-bird).
- Paid add-ons per person for sign-up sessions.
- Finance can adjust one group's fee with a reason, logged.
- Deferred to 2B-2: promo codes, installment plans, tax lines.

Answer: Go with the recommendation.

Decision: The 2B-1 price rules are category prices, group price, group cap, date tiers, session add-ons and per-group adjustments.

### L7

Status: current

Question: What happens to set fees when prices or the group change (C-08, C-09, C-10)?

Recommended Answer:
- The server works out the fee at submit and stores it on the registration. Later price changes leave existing registrations alone unless Finance chooses "Apply new prices" for chosen groups.
- An added person is priced at today's rules; the balance rises.
- A removed person lowers the balance; if paid exceeds owed, "Refund due" appears for Finance. Never an automatic refund.

Answer: Go with the recommendation.

Decision: Stored server-computed fees; re-pricing only by Finance; overpayment shows Refund due.

### L8

Status: current

Question: Must a group pay to hold its place?

Recommended Answer: A per-event setting "Payment needed to confirm", off by default. Off: registering holds the place; pay now, report Zelle or check, or pay at check-in; reminders except for pay-at-check-in. On: a card payment must finish within 30 minutes or the place is released and the registration returns to a saved draft.

Answer: Go with the recommendation.

Decision: "Payment needed to confirm" setting, off by default; when on, a 30-minute hold.

### L9

Status: current

Question: How does a group pay by card?

Recommended Answer:
- Pay on the result screen, on My registration ("Pay $300 now") and as a button in confirmation and reminder emails.
- Stripe Checkout (hosted), in the browser on web and an in-app browser on phones; card, Apple Pay, Google Pay; returns to My registration with "Payment processing…" until Stripe confirms.
- Full balance by default, plus "Pay another amount" (minimum $50, per-event setting, on for the convention).
- A second tap reopens the same payment page.

Answer: Go with the recommendation.

Decision: Hosted Stripe Checkout from three entry points; full or part payment with a per-event minimum.

### L10

Status: current

Question: How do Zelle and checks work?

Recommended Answer:
- The organizer enters Zelle email or phone and name, and check payee and mailing address, shown in English and Gujarati.
- "I paid by Zelle" (amount, date, optional sender name) and "I'm mailing a check" (number) create a Pending report.
- Finance confirms with the actual amount received (C-15) or rejects with a reason (C-14; the group is emailed and returns to unpaid).
- Cash and door payments are recorded only by Finance (and later check-in volunteers).
- Pending money shows separately, pauses reminders and never counts as paid.

Answer: Go with the recommendation.

Decision: Family-reported Zelle and check payments are Pending until Finance confirms or rejects them.

### L11

Status: current

Question: What if a card payment fails or is abandoned?

Recommended Answer: A decline is shown on Stripe's page; CrewPoint records nothing; the group stays unpaid with Pay still available; no receipt or email (C-17). Closing the page changes nothing. Only Stripe-confirmed payments are recorded, once each (C-18). With "Payment needed to confirm", an unfinished payment releases the place after 30 minutes, the registration returns to a saved draft and a "Your place wasn't kept" email is sent.

Answer: Go with the recommendation.

Decision: Only confirmed provider events create payments; failures and abandonment leave state unchanged except the hold release.

### L12

Status: current

Question: How do payments fit the waitlist and offers?

Recommended Answer: Without "Payment needed to confirm", accepting an offer confirms as today and the fee is then due. With it, Accept opens the payment page, the offer keeps its expiry and the place is confirmed only when payment is confirmed; a payment arriving after the offer expired is refunded automatically, the only automatic refund. Waitlisted groups are never asked to pay until they have a place.

Answer: Go with the recommendation.

Decision: Offers interact with payment only when "Payment needed to confirm" is on; late payments on expired offers are refunded automatically.

### L13

Status: current

Question: How does the donation box on the registration form work?

Recommended Answer:
- An optional Donation step before Review, turned on per event, with the organizer's heading and note in English and Gujarati.
- Suggested amounts set by the organizer (for example $25, $51, $101, $251), "Other amount" and "No, thank you" (the default); nothing pre-selected.
- Kept apart from the fee: Review shows "Fee $300 · Donation $51 · Total $351"; one payment covers both.
- Families can change or remove an unpaid donation, or donate more from My registration.
- With Zelle or check, the donation is part of the amount sent; Finance records the split when confirming.

Answer: Go with the recommendation (the owner raised the donation box: "besides fees for the convention, attendees can donate whatever amount of money they want, to help with convention expenses").

Decision: Optional donation step with suggested amounts; donations are separate lines from fees.

### L14

Status: current

Question: Donation receipts and visibility?

Recommended Answer: Receipts show "Registration fee" and "Donation" as separate lines; for a nonprofit with an EIN, the donation line carries the standard no-goods-or-services wording. Finance totals separate fees and donations, with a donor list. Amounts are visible only with money permission; never to other families. Public thank-you lists are 2C.

Answer: Go with the recommendation.

Decision: Separate fee and donation lines everywhere; donation amounts private to money.read.

### L15

Status: current

Question: Cancellations and the refund policy (C-06, C-13)?

Recommended Answer: The refund policy is a setting (for example full refund of the fee until a date, 50% until a later date, none after; whether the card fee is kept), shown on Review and on receipts in both languages. When a family cancels, My registration shows the refund their policy gives and a refund request goes to Finance. Donations are not refunded on cancellation unless Finance chooses.

Answer: Go with the recommendation.

Decision: Refund policy setting with dated percentages; cancellation creates a refund request, not a refund.

### L16

Status: current

Question: Who issues refunds, and how? Chargebacks?

Recommended Answer: Finance issues every refund from the group's registration page (no automatic refunds except L12's case). Card payments refund through Stripe, full or part, back to the card in 5–10 days. Zelle, check and cash refunds are paid outside CrewPoint and recorded with method and reference. Each refund emails a refund receipt, writes the change log and updates the balance. Chargebacks (C-19): Finance is emailed and notified in the app; the group shows Disputed and the balance returns to owing; responding happens in the organizer's Stripe dashboard.

Answer: Go with the recommendation.

Decision: Refunds are Finance actions; chargebacks alert Finance and mark the group Disputed.

### L17

Status: current

Question: Who can do what with money?

Recommended Answer: Use the existing permissions. money.read: see fees, payments, donations, balances and totals. money.record: confirm or reject Zelle and checks, record cash and checks, adjust one group's fee with a reason. money.refund: issue refunds, apply new prices, change price rules, refund policy and payment details. money.dueAtDoor: see one group's balance and record a desk payment. Only the Owner connects or disconnects Stripe.

Answer: Go with the recommendation (accepted with the PDF change).

Decision: money.read, money.record, money.refund and money.dueAtDoor as above; Stripe connection is Owner-only.

### L18

Status: current

Question: Reminders about unpaid balances?

Recommended Answer: Email to the group's contact in their language 7 days after registering, then every 14 days, and 14 days before the event; stops when paid, pending or paying at check-in (the final-week message then shows only "Balance due at check-in: $300"). A change raising the balance (C-09) or a partial payment (C-16) restarts it for the new amount. Finance can "Send reminders now". Also sent as a push to app users.

Answer: Go with the recommendation (accepted with the PDF change).

Decision: Scheduled balance reminders with the stated cadence and stop rules.

### L19

Status: current

Question: What Finance sees, exports, and the nightly check?

Recommended Answer: A Money screen with totals (fees billed, paid, pending, outstanding, refunded, donations, card fees: net and gross), every group with its payment status, filterable, opening that group's payments and history. CSV exports of every payment and refund and each group's balance. A nightly check compares Stripe with CrewPoint; any difference emails Finance and stays listed until resolved.

Answer: Go with the recommendation, with PDF reports moved into 2B-1 (L21).

Decision: Money screen, CSV and PDF exports, and a nightly reconciliation.

### L20

Status: current

Question: What ships by late January (2B-1), and what waits (2B-2)?

Recommended Answer: 2B-1: Stripe connection, price rules, fees on submit and edit, card with Apple Pay and Google Pay, Zelle and check reports, cash and desk payments, partial payments, donations, refund policy and refunds, chargeback alerts, email receipts in English and Gujarati, reminders, the Money screen, CSV exports, the nightly check, "Payment needed to confirm". Everything in the event's currency. 2B-2: promo codes, installment plans, tax lines, ACH bank debit, PDF receipts and reports, importing payment status (X-04), a platform fee.

Answer: "move pdf receipts and reports to before feb please".

Decision: PDF receipts and PDF finance reports move into 2B-1; the rest of the split stands.

### L21

Status: current

Question: How do we make Gujarati PDFs correctly?

Recommended Answer: Build receipts and finance reports as PDFs on the server with a renderer that shapes Gujarati (a headless browser printing HTML). Receipts are attached to the receipt email and downloadable from My registration; Finance downloads reports from the Money screen. The app's existing PDF exports move to the same renderer in Stage 3. Before building on it, check a test receipt with ક્ષ, શ્ર and દેરોદ on the owner's phone.

Answer: Go with the recommendation.

Decision: Server-side HTML-to-PDF with a headless browser and bundled Noto Sans Gujarati, proven by a shaping check first.

Reason: The app's Dart PDF library does not shape Gujarati conjuncts (issue #29).

### L22

Status: current

Question: What does a receipt contain?

Recommended Answer: Organizer legal name and address, EIN when entered; a receipt number unique within the event with an organizer-set prefix (for example DGC-2027-0042); date; group and contact names; each line (fee by person and age band, donation); payment method and reference (for example "Check #1043"); amount paid and balance still due; the refund policy in one line; nonprofit donation wording. Refunds get their own numbered refund receipt. In the group's language, with amounts and numbers the same in both.

Answer: Go with the recommendation.

Decision: Numbered payment and refund receipts with the listed content.

### L23

Status: current

Question: Stripe on dev, staging and live?

Recommended Answer: Test mode on dev and staging with Stripe's test cards only; live mode only on live. The owner creates Sookoon LLC's own Stripe platform account and turns on Connect; Claude adds its secret keys to each project's server settings, never to the app.

Answer: Go with the recommendation.

Decision: Per-flavor Stripe modes; platform keys are server secrets per project.

### L24

Status: current

Question: Getting the convention ready to take payments?

Recommended Answer: By January 15, 2027 the convention's nonprofit connects its own Stripe account through CrewPoint's link on live (EIN and bank details, verified by Stripe within days). Before registration opens, one real $1 payment and refund on live from the owner's card. Both added to the to-do list as the owner's.

Answer: Go with the recommendation.

Decision: Nonprofit onboarding by Jan 15, 2027 and a $1 live payment and refund before opening.

### L25

Status: current

Question: Payments at the check-in desk before Stage 5?

Recommended Answer: In 2B-1 Finance records desk payments from the Money screen by searching the group's name. The volunteer desk view showing only a group's balance (money.dueAtDoor) comes with Stage 5 check-in.

Answer: Yes.

Decision: Desk payments in 2B-1 go through Finance; the volunteer view is Stage 5.

### L26

Status: current

Question: Merging duplicate registrations that have payments?

Recommended Answer: All payments, refunds and donations move to the kept registration; its fee is worked out again for the merged people; overpayment shows Refund due; nothing is refunded or charged automatically; the change log records what moved.

Answer: Yes.

Decision: Merge moves money records and re-prices the kept registration.

### L27

Status: current

Question: Showing prices before and during registration?

Recommended Answer: The public event page shows a short price summary in both languages (for example "$150 per adult (18+), children free; early-bird until Mar 1"), never how many have paid. The form shows a running total as people are added, worked out on the device from the same rules as the server and tested against shared examples. The server's figure counts; Review shows the server's if they differ.

Answer: Go with the recommendation.

Decision: Public price summary and a client-side running total checked against the server.

### L28

Status: current

Question: When must the balance be paid?

Recommended Answer: An optional "Pay by" date per event, shown on My registration, receipts and reminders. After it nothing happens automatically; unpaid groups stay registered and are listed under "Overdue". Pay-at-check-in groups are never overdue. Empty for the convention unless the owner wants one.

Answer: Go with the recommendation.

Decision: Optional pay-by date with an Overdue list and no automatic action.

### L29

Status: current

Question: Fees on personal RSVP links?

Recommended Answer: Personal RSVP links stay free in 2B-1; fees and donations apply only to the registration form. RSVP-link payments can come in 2B-2.

Answer: Go with the recommendation.

Decision: No fees or donations on personal RSVP links in 2B-1.

### L30

Status: current

Question: Keeping payment records when an account is deleted (Z-06)?

Recommended Answer: Payment, refund and donation records are kept for 7 years even if the account is deleted; the name on them is replaced by the receipt number, keeping amounts, dates and methods. The privacy policy gains a line for the lawyer to confirm.

Answer: Go with the recommendation.

Decision: Seven-year retention of anonymised money records; privacy policy line added.

### L31

Status: current

Question: Where do organizers set up money?

Recommended Answer: A "Fees and payments" screen in Event settings: Stripe (Owner only; not connected, verification pending, ready), prices, ways to pay (card, Zelle, check, cash, pay at check-in, each on or off), the processing-fee help box, "Payment needed to confirm", pay-by date and minimum part-payment, the donation box, the refund policy, and receipt details (legal name, address, EIN, nonprofit yes/no, receipt prefix). Templates turn on sensible ways to pay (Convention: card, Zelle, check, pay at check-in) and never set prices.

Answer: Go with the recommendation.

Decision: One settings screen in Event settings; templates set payment methods but not prices.

### L32

Status: current

Question: What does a family see on My registration?

Recommended Answer: A Payments section: the fee by person ("Amit (Adult) $150 · Riya (Child) $0"), the donation and total, each payment with method, date and status (Paid, Pending, Rejected with the reason), refunds, the balance due in large type with its status icon and colour, Pay, I paid by Zelle, I'm mailing a check, Download receipt per payment, and the refund policy in one line (and, when cancelling, the refund the policy gives).

Answer: Go with the recommendation.

Decision: A Payments section on My registration with the listed content and actions.

### L33

Status: current

Question: What does the committee see in People and Registration?

Recommended Answer: People rows show each group's payment status with an icon, and a Payment filter shows one status. A group's registration page gains a Money section: the breakdown, Confirm or Reject on pending reports, Record payment, Adjust fee, Refund and the history. The Registration summary gains a money line ("$2,550 billed · $1,650 paid · $300 pending · $600 outstanding") opening the Money screen.

Answer: Go with the recommendation.

Decision: Payment status and filter on People; a Money section on the group registration page; a money line on the summary.

### L34

Status: current

Question: How does Finance hear about things?

Recommended Answer: Right away by email and push: chargebacks, nightly-check differences, a family cancelling with a refund due. One daily summary email: new Zelle and check reports to confirm, payments received that day, donations. Sent to everyone with money.record; each can mute the daily summary.

Answer: Go with the recommendation.

Decision: Immediate alerts for chargebacks, mismatches and refund requests; a mutable daily summary.

### L35

Status: current

Question: When the committee cancels a registration that has payments?

Recommended Answer: A "refund due" appears for Finance suggesting a full refund (the organizer cancelled); Finance can change the amount. A family cancelling themselves gets the policy's suggestion. Finance always issues it; nothing is automatic.

Answer: Go with the recommendation.

Decision: Committee cancellation suggests a full refund; family cancellation suggests the policy amount.

### L36

Status: current

Question: If a whole event is cancelled?

Recommended Answer: 2B-2 adds "Refund everyone" for the Owner with a confirming summary. Until then cancelling an event with payments shows the Owner every group's refund due for Finance.

Answer: Go with the recommendation.

Decision: Bulk refunds are 2B-2; 2B-1 lists refunds due when an event with payments is cancelled.

### L37

Status: current

Question: Fees for groups added by hand, imported, or walking in (F9)?

Recommended Answer: Every group in an event with prices gets its fee worked out the same way, however it arrived; a walk-in added at the door shows "$300 due" and Finance records the cash. Finance can mark a group "No fee" (staff, volunteers, guests of honour), logged; such groups never get reminders.

Answer: Go with the recommendation.

Decision: Fees apply to every group in a priced event; "No fee" is a logged Finance choice.

### L38

Status: current

Question: How do we test it?

Recommended Answer: No automated test reaches Stripe: the server talks to Stripe through one replaceable gateway, fed fake events (including duplicated and out-of-order ones) under the emulators; the app uses a fake payment service. C-01 to C-20 become acceptance tests. Shared price examples run on the device total and the server fee. On dev, real payments in Stripe test mode with Stripe's CLI forwarding events. A real-device checklist: card in iPhone Safari and the app, Apple Pay, Google Pay on Android, a declined card, a refund, then the $1 live payment and refund.

Answer: Go with the recommendation.

Decision: Gateway seam and fakes in automated tests; Stripe test mode and a device checklist for manual verification.

### L39

Status: current

Question: Owner follow-up 2: reopening the same Stripe Checkout session.

Answer: Reuse an open session only if the amount and items are unchanged; otherwise expire it and create a new one. Expiry is 30 minutes when "Payment needed to confirm" is on, otherwise Stripe's 24-hour default. Added by Claude and accepted: email Pay buttons open CrewPoint, which reuses or creates the session, never a Stripe URL directly.

Decision: Checkout sessions are keyed by registration, amount and items; any change expires and replaces the session; 30-minute or 24-hour expiry; emails link to CrewPoint.

### L40

Status: current

Question: Owner follow-up 3: how is a partial payment split between fee and donation?

Answer: Apply payments to the fee first and the donation last. Refunds come off the fee; donations are refunded only when Finance chooses.

Decision: Allocation order fee then donation; refunds reduce the fee portion unless Finance targets the donation.

### L41

Status: current

Question: Owner follow-up 4: IRS 501(c)(3) receipt wording.

Answer: Every receipt prints fee and donation as distinct lines. For an organizer marked 501(c)(3), the donation line carries the organization's legal name, EIN, date and the statement that no goods or services were provided in exchange for the donation amount; the fee line says it is a registration fee and not deductible. The same wording in Gujarati, with the English kept on the PDF.

Decision: Donation-specific IRS acknowledgment on server-rendered receipts, bilingual with the English always present.

### L42

Status: current

Question: Grounding corrections to the owner's brief.

Answer: The convention is Jul 16–19, 2027 with about 350–400 people; registration opens February 2027; the platform is designed for 5,000 and tested at 2,000. Firestore fields stay camelCase, matching the codebase, not snake_case. Registration money joins the existing registration, tally, outbox, permission and seam patterns.

Decision: Follow existing conventions (camelCase fields, server-only writes, callables, seams); design for 5,000 and test at 2,000.

</details>
