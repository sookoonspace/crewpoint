---
type: Spec
title: "Stage 2B: Money"
---

> Local copy of the Stage 2B Spec, [#321](https://github.com/sookoonspace/crewpoint/issues/321). The GitHub issue is the source of truth; its Interview Ledger is copied to `ai_specs/stage-2b-money-interview-ledger.md`.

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
2. Each registration has a payment status shown with an icon and colour together: **Unpaid**, **Pending** (a reported Zelle or check not yet confirmed), **Partly paid**, **Paid**, **Refunded**, **Disputed**, plus **No fee** for a group Finance marked so. "Refund due" is a separate flag when payments exceed the fee. The status looks at the fee only, never the donation, derived in this order: No fee if marked; Disputed while a dispute is open; Refunded when everything paid was refunded and the registration is cancelled; Paid when the balance due is $0 or less; Pending when a report is pending and nothing is confirmed; Partly paid when something is paid; otherwise Unpaid. A group that chose pay at check-in shows its status with the note "Paying at check-in". [L1, L7, L37, L43]
3. All amounts are whole minor units (cents) in the event's currency. Families abroad are charged in the event's currency. In 2B-1 prices can be set only for currencies with two decimal places that Stripe supports; other currencies offer no Fees and payments. Once an event has prices or any money record, `changeEventCurrency` refuses with `details.reason: "moneyExists"`. [L20, L43]

### Stripe connection

4. Money goes through Stripe Connect with Standard accounts and direct charges on the organizer's connected account. CrewPoint takes no platform or application fee. Sookoon's platform account never holds organizer money. [L2, L3]
5. Only the Owner connects or disconnects the event's Stripe account, from Fees and payments, through Stripe's onboarding link. The screen shows Not connected, Verification pending or Ready. An event without a ready account offers only the offline ways to pay. [L3, L17, L31]
6. Dev and staging use Stripe test mode with test cards only; live mode exists only on prod. Platform secret keys and the webhook signing secret are server secrets per project and never reach the app. [L23]

### Prices and fees

7. Price rules per event: a price per person by category (age band, age on the event's first day as today); an optional flat price per group; an optional cap per group; optional date tiers (for example early-bird until a date); and optional paid add-ons per person for sign-up sessions. Promo codes, installments and tax lines are not in 2B-1. [L6]
7a. A fee is worked out in this order: (1) each person's price for their category from the date tier in force on that person's pricing date (the day they were added); a person with no category pays the event's default price (`prices.uncategorised`, else $0) and is flagged for Finance; (2) add the flat group price; (3) cap the sum of (1) and (2) at the group cap; (4) add session add-ons, which the cap never covers; (5) add Finance's adjustments; (6) never below $0. Each person's line keeps its pricing date, so removing a person removes exactly that line and the cap is applied again. [L6, L7, L43]
8. The server works out a group's fee when it submits, by the pure pricing rules, and stores the fee with its lines (per person and category, group price, cap applied, add-ons, adjustments) on the registration. Clients never write fees. [L7]
9. Later price changes do not change existing registrations unless Finance chooses "Apply new prices" for chosen groups. A person added later is priced at the rules in force that day; a person removed lowers the fee; when payments exceed the new fee, "Refund due" appears for Finance and nothing is refunded automatically. [L7]
10. Finance can adjust one group's fee by an amount with a reason, and mark a group "No fee"; both are logged in the change log. "No fee" groups never get reminders. [L6, L37]
11. Every group in an event with prices gets its fee worked out the same way however it arrived: registered, added by hand, imported, completed by link, or walked in at the door. [L37]
12. The public event page shows a short price summary in both languages (for example "$150 per adult (18+), children free; early-bird until Mar 1") and never shows how many have paid. [L27]
13. The form shows a running "Fee so far" as people are added, worked out on the device from the same rules as the server, both tested against shared examples. Review shows the server's fee, which wins if they differ. `getRegistrationForm` and `getEventPage` return the price rules, ways to pay (with Zelle and check details), donation box, refund policy and pay-by date the form and page need; never the receipt's EIN or any group's money. [L27, L43]
14. Personal RSVP links carry no fee and no donation in 2B-1. [L29]

### Ways to pay

15. An event turns each way to pay on or off: card (with Apple Pay and Google Pay), Zelle, check, cash, and pay at check-in. Templates set sensible defaults (Convention: card, Zelle, check, pay at check-in) and never set prices or amounts. Cash on shows families "Pay cash at check-in" with the amount; Finance records it when received. [L31, L43]
16. **Card:** Pay appears on the submit result, on My registration ("Pay $300 now") and as a button in confirmation and reminder emails. It opens Stripe Checkout (hosted) in the browser on web and an in-app browser on phones (`IPaymentService`). On web, Stripe returns to `/e/:eventSlug/registration?checkout=done`. On phones, Stripe returns to a small server page ("Payment received. Return to CrewPoint.") because links inside an in-app browser do not reopen the app; the app closes the in-app browser where the platform allows (`url_launcher`'s `closeInAppWebView`) and, on coming back to the foreground, reloads My registration. My registration shows "Payment processing…" while a payment page is open and not yet confirmed or expired. Cancelling or closing the page changes nothing. [L9, L43]
16a. Pay states: offline, Pay shows "You're offline. Payments need a connection." (checked through `IConnectivity`, never queued); while the payment page is being opened Pay is busy and further taps do nothing; a failure to open shows the reason inline with Try again; if Stripe is no longer Ready the card option disappears with "Card payments aren't available right now"; after 5 minutes of "Payment processing…" it adds "Still waiting for confirmation from the card company. You'll get an email when it's done." The Zelle and check forms refuse an amount of $0 or less or above 10 times the balance, and a date in the future, beside the field; they need a connection. [L43]
17. The family pays the Amount to pay (Requirement 29a) by default, or "Pay another amount" when the event allows part payments, at or above the event's minimum; when less than the minimum is left, the whole remainder can always be paid. Part payments and the minimum are owner settings (the convention: on, $50), not template defaults. [L9, L43]
18. A payment page is reused only while its amount and items are unchanged; any change (another amount, a donation, people added or removed) expires the open page at Stripe and opens a new one. A page lasts 30 minutes when "Payment needed to confirm" is on, otherwise 24 hours. Email Pay buttons open CrewPoint, which reuses or creates the page, never a Stripe address directly. [L39]
19. A declined or abandoned card payment records nothing: no payment, receipt or email; Pay stays available. Only payments the provider confirms are recorded, each exactly once, whatever the number of taps or repeated provider events. [L11]
20. **Zelle and checks:** the organizer enters the Zelle email or phone and name, and the check payee and mailing address, shown to families in English and Gujarati with Copy buttons (no bank deep link). "I paid by Zelle" (amount, date, optional sender name) and "I'm mailing a check" (number) create a Pending report. [L10]
21. Finance confirms a report with the amount actually received, which may differ from the amount reported or owed, or rejects it with a reason; a rejection emails the family and the group returns to unpaid. Pending money is shown separately, pauses reminders and never counts as paid. [L10]
22. **Cash and door payments** are recorded only by people with money.record (and, from Stage 5, money.dueAtDoor at check-in), with method and reference. In 2B-1 desk payments go through Finance from the Money screen by searching the group's name. [L10, L25]
23. **Pay at check-in:** a group may choose it (and undo it) from My registration where the event allows; it is never overdue and gets no unpaid reminders; instead, 14 days before the event it gets one `balanceAtCheckIn` message showing only "Balance due at check-in: $N". [L8, L18, L28, L43]

### Holding places and offers

24. "Payment needed to confirm" is a per-event setting, off by default. When off, registering holds the place as today and the fee is due afterwards. [L8]
25. When on, submitting holds the places for 30 minutes while the card payment finishes; a confirmed payment confirms the registration (submitted, or pending with review on); otherwise the places are released, the registration returns to a saved draft and the contact gets "Your place wasn't kept". [L8, L11]
25a. A hold is released only when Stripe reports the payment page expired, or when the server has asked Stripe and the page is closed and unpaid; the scheduled release never releases a hold whose page may still complete. A payment that still arrives after its hold was released confirms the registration if the places are still free, otherwise it is refunded automatically and the contact gets "Your place wasn't kept" with the refund. [L11, L43]
25b. With "Payment needed to confirm" on, the submit offers card only, and paying the Amount to pay, or at least the minimum when part payments are on, confirms the place; Zelle, check, cash and pay at check-in are for the rest after the place is confirmed. The setting can be turned on only while the Stripe account is Ready; if the account stops being Ready the setting turns off by itself, open holds keep their pages, and the Owner and Finance are alerted. [L8, L31, L43]
26. Waitlisted groups are never asked to pay until they have a place. When payment is needed, Accept on an offer opens the payment page; the offer keeps its expiry; the place is confirmed only when payment is confirmed; a payment confirmed after the offer expired is refunded automatically. Requirements 25a and 26 are the only automatic refunds. [L12, L43]

### Donations

27. An event may turn on a Donation step before Review, with its own heading and note in English and Gujarati and suggested amounts (for example $25, $51, $101, $251), "Other amount" and "No, thank you", which is the default; nothing is pre-selected. [L13]
28. An event may turn on an optional, never pre-ticked "Add $X to help cover processing fees" box on Review; it is a donation line ("Help with processing fees"). No fee ever depends on the payment method. [L4]
29. Review shows fee, donation and total ("Fee $300 · Donation $51 · Total $351"); one payment covers both. Families can change or remove an unpaid donation, or donate more later from My registration. With Zelle or check, Finance records the split when confirming. [L13]
29a. **Amount to pay** is the balance due plus any pledged donation not yet received. Pay, Review's Total and email Pay buttons use it. Payment status, Overdue and reminders look at the fee's balance due only: a family whose fee is paid is Paid even with a pledge outstanding, and My registration then shows "Donation not yet sent: $N" with Pay. The Money screen's Outstanding is fees only; donations show as pledged and received. [L13, L40, L43]
29b. A family changes or removes an unpaid donation, or gives more, through `setDonation`; changing it expires any open payment page (Requirement 18). [L13, L39, L43]
30. A payment goes to the fee first and the donation last. [L40]

### Refunds, cancellations and disputes

31. The refund policy is a setting of dated percentages of the fee (for example 100% until Jun 1, 50% until Jul 1, 0% after) and whether the card fee is kept; it shows on Review and on receipts in both languages. [L15]
32. When a family cancels, My registration shows the refund their policy gives and a refund request reaches Finance. When the committee cancels a paid registration, the suggestion is a full refund. Donations are not refunded on cancellation unless Finance chooses. [L15, L35]
33. Finance issues every refund from the group's registration page, full or part. Card refunds go through Stripe to the original card; Zelle, check and cash refunds are paid outside CrewPoint and recorded with method and reference. Each refund emails a numbered refund receipt, writes the change log and updates the balance. Refunds come off the fee portion unless Finance targets the donation. [L16, L40]
33a. A refund made outside CrewPoint in the organizer's Stripe dashboard (a `charge.refunded` with no CrewPoint refund behind it) is recorded as a refund "made in Stripe", gets a refund receipt, and alerts Finance at once. [L16, L43]
33b. A card refund that Stripe later reports as failed (`charge.refund.updated` with status `failed`, or `refund.failed`) is reversed by a new entry, the group shows Refund due again, and Finance is alerted at once. [L16, L43]
33c. A family's cancellation with money paid stores a refund request on the registration's money record (`refundRequest`: suggested amount by the policy, `at`, `by`), shown to Finance under Refund due until Finance refunds or dismisses it with a reason. [L15, L35, L43]
34. A chargeback alerts Finance at once by email and push, marks the group Disputed and returns the disputed amount to owing; a won dispute restores it. Responding happens in the organizer's Stripe dashboard. [L16]
35. Cancelling an event that has payments lists every group's refund due for Finance; "Refund everyone" is 2B-2. [L36]
36. Merging duplicates moves all payments, refunds and donations to the kept registration, works its fee out again for the merged people, shows Refund due on overpayment, and logs what moved; nothing is charged or refunded automatically. [L26]

### Receipts

37. Every confirmed payment and every refund gets a receipt numbered uniquely within the event with an organizer-set prefix (for example DGC-2027-0042), emailed to the contact with a PDF attached and downloadable from My registration. [L21, L22]
38. A receipt shows: the organizer's legal name and address and, when entered, EIN; the receipt number and date; the group and contact names; the fee lines by person and age band; the donation line; the payment method and reference (for example "Check #1043"); the amount paid and balance still due; and the refund policy in one line. [L22]
39. Fee and donation are always separate lines. For an organizer marked 501(c)(3), the donation line carries the organization's legal name, EIN, date and the statement that no goods or services were provided in exchange for the donation amount; the fee line says it is a registration fee and not tax-deductible. [L14, L41]
40. Receipts are in the group's language; a Gujarati receipt keeps the English tax wording beside the Gujarati; amounts and numbers are identical in both. PDFs render Gujarati correctly (conjuncts such as ક્ષ and શ્ર, and દેરોદ). [L21, L41]

### Reminders and alerts

41. Unpaid-balance reminders go by email (and push for app users, in a new `money` push category people can mute) to the contact in their language 7 days after registering, then every 14 days, and once 14 days before the event; they look at the fee's balance due only and stop while paid, pending, "No fee" or pay at check-in. A rise in the balance or a partial payment restarts them for the new amount. Finance can "Send reminders now". [L18, L37, L43]
42. An optional "Pay by" date shows on My registration, receipts and reminders; after it nothing happens automatically and unpaid groups appear under "Overdue". [L28]
43. Finance (everyone with money.record) gets immediately, by email and push: chargebacks, reconciliation differences, and refund requests from cancellations. Once a day: new Zelle and check reports to confirm, payments received that day and donations; each person can mute the daily summary from the Money screen (`muteFinanceSummary` on their member document, through `setFinanceSummaryMute`). [L34, L43]

### Screens

44. Event settings gains **Fees and payments** (opens with `event.manage` or money.refund, so the Finance role reaches it; changes need money.refund; Stripe connection Owner-only): Stripe status and Connect; prices; ways to pay with Zelle and check details; processing-fee help box; "Payment needed to confirm", pay-by date, part payments and minimum; donation box; refund policy; receipt details (legal name, address, EIN, 501(c)(3) yes/no, receipt prefix). [L31]
45. **My registration** gains a Payments section: fee by person ("Amit (Adult) $150 · Riya (Child) $0"), donation and total, each payment with method, date and status (Paid, Pending, Rejected with its reason), refunds, the balance due in large type with its status icon and colour, and Pay, I paid by Zelle, I'm mailing a check, Download receipt, and the refund policy line. [L32]
46. **People** shows each group's payment status with an icon on its row and gains a Payment filter (money.read). A group's **registration page** gains a Money section: the breakdown, Confirm or Reject on pending reports, Record payment, Adjust fee, No fee, Refund and the money history. The **Registration summary** gains a money line ("$2,550 billed · $1,650 paid · $300 pending · $600 outstanding") opening the Money screen. The registration page and the summary open with `registrations.manage` or money.read: someone with only money.read (the Finance role) sees them with the Money section and money line, and the registration actions (approve, waitlist, reinstate, cancel, resend, merge) stay `registrations.manage` only; `getGroupRegistration` and `getRegistrationSummary` accept either permission and return money only with money.read. [L33, L17, L43]
47. A **Money** screen (money.read) shows totals (fees billed, paid, pending, outstanding fees, refunded, donations pledged and received, card fees: gross and net) from `moneyTally/current`, Overdue and Refund due lists, reconciliation differences with Mark resolved (a note, `resolveMoneyCheck`), and every group with its payment status, paged 50 at a time by name through People's payment filter and searchable by name (the desk payments of Requirement 22), opening its registration page; it exports every payment and refund and each group's balance as CSV and as PDF reports. Nothing loads every group at once. [L19, L25, L28, L43]
48. Donation amounts and all money are visible only with money.read (and a family's own on My registration through `getMyRegistration`); never to other families, and never to someone with `registrations.manage` or `participants.read` alone. Only the payment status (no amounts) is copied onto the group for People's filter. [L14, L43]

### Records and reconciliation

49. Payments, refunds, adjustments and dispute changes are an append-only money record written only by the server, from a verified provider event or a permitted person's callable, each with an idempotency key so retries, double taps and repeated provider events never record twice. Balances and totals are derived from it. [L11, L19]
50. A nightly check compares each connected account's Stripe activity carrying this event's and this project's tags with CrewPoint's record; any difference emails Finance and stays listed on the Money screen until Finance marks it resolved with a note. Activity without CrewPoint's tags (the organizer's other sales, other events, another CrewPoint project sharing Stripe test mode) is ignored. [L19, L43]
51. Money records are kept for 7 years even after an account is deleted. The person's name on them becomes "Deleted user", keeping receipt numbers, dates, amounts and methods. Their receipt PDFs are rebuilt with the same receipt number, date and amounts and only the name replaced by "Deleted user", and are never emailed again. Sender names on their payment reports are cleared. The privacy policy gains a line for the lawyer to confirm. [L30, L44]

### Readiness

52. The convention's nonprofit connects its Stripe account on prod by January 15, 2027, and one real $1 payment and refund on prod succeeds before registration opens; both are owner items on the to-do list. [L24]
53. Every new screen meets the quality floor: 48 px tap targets, 320 px width at 200% text, dark mode, status with icon and colour, a `domain.feature.action` key on every interactive widget, and English and Gujarati strings through ARB. [L42]
54. The server-side PDF renderer is proven first: a prototype on dev renders a Gujarati receipt (ક્ષ, શ્ર, દેરોદ) in Cloud Functions within its memory and time limits, and the owner checks it on their phone, before receipt and report work builds on it. [L21, L45]

## Technical Decisions

1. **Data model** (camelCase, under `events/{eventId}`, written only by the server unless stated) [L42]:
   - `settings.money` on the event: `prices` (`byCategory`, `uncategorised`, `perGroup`, `groupCap`, `tiers` with `until` dates in milliseconds, `addOns` by session ID), `methods` (`card`, `zelle` with `to` and `name`, `check` with `payee` and `address`, `cash`, `atCheckIn`), `processingHelp`, `paymentToConfirm`, `payBy`, `partPayments` with `minimum`, `donation` (`on`, `heading` and `note` as `{en, gu?}`, `suggested`), `refundPolicy` (dated percentages, `keepCardFee`), `receipt` (`legalName`, `address`, `ein`, `charity501c3`, `prefix`). Saved only by a `saveMoneySettings` callable (money.refund), logged to `settingsLog`.
   - `moneyAccount/current`: the Stripe account ID and status, written by onboarding and `account.updated`; readable with money.read.
   - `registrations/{id}/money/current` (read only with money.read; never on the registration itself, which `registrations.manage` reads): `fee` (`lines` with each person's `pricedOn`, `groupPrice`, `capApplied`, `addOns`, `adjustments`, `total`, `pricedAt`), `donation` (`pledged`, `received`), `paid`, `pending`, `refunded`, `balanceDue`, `amountToPay`, `status`, `refundDue`, `refundRequest`, `overdue`, `noFee`, `atCheckIn`. Only `paymentStatus` (no amounts) is mirrored onto the group and the registration for People's filter and the registration page; rules lock all of them. Families get their own through `getMyRegistration`.
   - `ledger/{entryId}`: append-only entries (`kind`: payment, refund, refundReversed, adjustment, transfer, disputeOpened, disputeWon, disputeLost; `method`; `amount` in cents; `feePart`, `donationPart`; `registrationId`; `reference`; `by` (an account ID, never a name); `at`; `idempotencyKey`; provider IDs; `madeInStripe` for Requirement 33a). No update or delete, even by the server's own code paths. Read with money.read.
   - `paymentReports/{id}`: Zelle and check reports (`pending`, `confirmed`, `rejected` with reason), the only family-created money input, through a callable. Read with money.read; families see theirs through `getMyRegistration`.
   - `checkouts/{id}`: open payment pages (`registrationId`, `amount`, `itemsHash`, provider session ID, `expiresAt`, `status`). No client access.
   - `receipts/{number}` with the PDF in Storage at `events/{eventId}/receipts/{number}.pdf` (readable by the group's contact and linked adults and money.read).
   - `moneyTally/current`: totals and `nextReceipt`, updated in the same transaction as each ledger entry; `moneyChecks/{date}` for reconciliation results with each difference's `resolved` (`by`, `at`, `note`). Both read with money.read.
   - Top-level `providerEvents/{providerEventId}` records each processed Stripe event for de-duplication. No client access.
   - Every Stripe Checkout session, payment and refund CrewPoint creates carries metadata `eventId`, `registrationId` and `project` (the Firebase project ID). [L43]
2. **Pure rules, twice:** `functions/src/money/pricing.ts` and `lib/app/features/money/domain/pricing.dart` work out fees from settings and people; both run `functions/test/fixtures/pricing_cases.json`, as `attends()` does. Allocation (fee first, donation last), balance and status derivation and the refund-policy calculation are pure functions with their own shared cases. [L6, L27, L40]
3. **Callables** (each exported from `functions/src/index.ts`, checked by `requirePermission` or group ownership, joining `roleMatrix.test.ts`): `saveMoneySettings`, `startStripeOnboarding`, `disconnectStripe` (Owner), `startCheckout` (contact or linked adult; reuses or replaces the page per Requirement 18), `reportPayment`, `confirmPaymentReport`, `rejectPaymentReport`, `recordPayment`, `adjustFee`, `setNoFee`, `applyNewPrices`, `issueRefund`, `getMoneySummary`, `exportMoney`, `sendBalanceReminders`, `getReceipt`, `setDonation` (contact or linked adult), `setPayAtCheckIn` (contact or linked adult), `dismissRefundRequest` (money.refund), `resolveMoneyCheck` (money.record), `setFinanceSummaryMute` (money.record, own setting). `getGroupRegistration` and `getRegistrationSummary` accept `registrations.manage` or money.read; `getMyRegistration`, `cancelRegistration` and `getRegistrationForm` gain money fields; `changeEventCurrency` gains the `moneyExists` refusal. Submit, update, cancel, offer, completion and merge paths call the pricing and money helpers on the server. [L17, L43]
4. **Webhook:** an HTTPS function receives Connect events, verifies Stripe's signature with the webhook secret, ignores events whose metadata lacks this project's tag or names an unknown event, records the event ID in `providerEvents` in the same transaction as its effect, and handles `checkout.session.completed`, `checkout.session.expired`, `charge.refunded`, `charge.refund.updated`, `refund.failed`, `charge.dispute.created`, `charge.dispute.closed` and `account.updated`. Out-of-order and repeated events are safe. [L11, L16, L39, L43]
5. **Stripe gateway seam:** every Stripe call on the server goes through one `PaymentGateway` interface (`StripeGateway` in production, `FakeGateway` in tests); secrets `STRIPE_SECRET_KEY` and `STRIPE_WEBHOOK_SECRET` per project in Secret Manager. Under emulators and `demo-` projects the gateway refuses, as the email transport does. [L23, L38]
6. **App seam:** `IPaymentService` (`paymentServiceProvider`) opens a payment page URL in the browser or an in-app browser and reports return; `FakePaymentService` records opened pages. Callables go through `MemberCalls`, with `FakeMemberCalls` extended. A new `features/money/` follows the data, domain, application, presentation split. [L38]
7. **PDFs on the server:** receipts and finance reports are HTML templates rendered to PDF by a headless browser in a dedicated function with enough memory, with Noto Sans Gujarati bundled. A prototype on dev, proving memory, cold start and shaping (ક્ષ, શ્ર, દેરોદ on the owner's phone), is the first Work Item and gates the work built on it (Requirement 54). The app's existing PDF exports keep their current builder until Stage 3. [L21, L45]
8. **Email:** new templates in both language files through the existing outbox: `paymentReceipt`, `refundReceipt`, `paymentReportRejected`, `balanceReminder`, `balanceAtCheckIn`, `placeNotKept` (also with the refund of Requirement 25a), `lateOfferRefunded`, and Finance's `financeAlert` and `financeDailySummary`. Attachments are named on the outbox message by their Storage path (`attachments: [{path, filename}]`), never stored in the document; `OutgoingEmail` gains `attachments` and the send function reads the files when sending. Pay buttons use the existing button-paragraph convention and link to CrewPoint. [L18, L34, L39, L43]
9. **Scheduled work:** daily reminders, the daily Finance summary, the nightly reconciliation (after the 03:00 tally recount) and the 30-minute hold release, with an injected clock in their pure parts. [L8, L18, L19, L34]
10. **Holding status:** with "Payment needed to confirm", a new registration status `awaitingPayment` holds places in `registrationTally/current` with an expiry, moving to `submitted` (or `pending` with review) on payment, or back to `draft` on release (Requirement 25a). Existing paths treat it as follows: `computeStats` counts it under `notConfirmed`; `recountTally` counts its places until the hold is released; `planOffers` and `nextGroupThatFits` treat its places as used; home's "Not confirmed yet" shows "Finishing payment" opening My registration; `RegistrationStatusIcon` and the committee's names gain it; the roster export shows it; `updateRegistration` refuses with `paymentOpen` while it holds; `cancelRegistration` releases the hold and expires the page; merge and duplicate matching skip it until it settles; `applyRegistrationMembership` grants nothing until it is submitted. [L8, L25, L43]
11. **Account deletion:** `deleteUserAccount` keeps ledger, receipts and reports, shows the person as "Deleted user", rebuilds their receipt PDFs with the same number, date and amounts and no email, and clears sender names on their payment reports; the retention period is a constant (7 years) for a later purge. [L30, L44]

## Testing Strategy

1. **TDD for pure logic**, one failing test at a time, no Flutter or Firebase imports: pricing (categories, group price, cap, tiers by date, add-ons, adjustments, no fee, added and removed people), allocation fee-first, balance and status derivation, refund-policy amounts, receipt numbering and the reminder schedule; shared fixtures run on both sides where both sides compute. [L6, L18, L27, L40]
2. **Backend tests** (Jest on `demo-crewpoint` emulators, gateway faked): every callable's success and refusal paths; rules for every new path and the role matrix; webhook signature refusal; duplicated, out-of-order and late provider events; concurrent `startCheckout` taps; offer acceptance racing its expiry with payment needed; hold release, including a payment arriving after release with and without room; refunds made in Stripe and failed refunds; events from another project or without CrewPoint tags ignored; Finance with only money.read reaching the registration page and summary but not their actions; `changeEventCurrency` refused once money exists; merge moving money; account deletion showing "Deleted user" and rebuilding receipts without email; email outbox entries in both languages; no real Stripe call possible (N-00). [L11, L12, L26, L30, L38]
3. **PDF tests:** receipt HTML rendered for English and Gujarati fixtures and checked for the required lines; the shaping check is manual. [L21]
4. **Widget tests** for Fees and payments, the form's running total and Donation step, Review totals, My registration's Payments section, the Zelle and check sheets, the Money screen and the group Money section, at 320 px with 200% text and in dark mode, in English and Gujarati. [L42]
5. **Robot journeys** (extending `RegistrationRobot` and the harnesses, `domain.feature.action` keys): a family registers with a donation and pays by card (fake service) and sees Paid with a receipt; a family reports Zelle and Finance confirms it; a family pays part, then the rest; Finance refunds a cancelled family; a held place expires with payment needed. [L38]
6. **Acceptance suite:** C-01 to C-20, Z-06 and GAP-WED-15 get tests named by ID; GAP-WED-15 (today only in `docs/guide/GAPS.md`) is added to `scenarios.json`; `scenarios.json` and `finished_scenarios.json` updated and the v4 report regenerated. [L38, L43]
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
