---
type: Interview Ledger
parent: stage-2b-money-spec.md
---

> Local copy of the Interview Ledger embedded in the Stage 2B Spec, [#321](https://github.com/sookoonspace/crewpoint/issues/321). Interview held Dec 7, 2026.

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

Note: the name replacement is superseded by L44 ("Deleted user").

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

### L43

Status: current

Question: Spec review (Dec 8, 2026): apply the 17 recommended changes from the refinement pass?

Answer: Approved all 17 (Finance access, Amount to pay, pricing order, hold race, phone return, card-only holds, money-only document, Stripe tags, Stripe-side refunds, new status paths, callables, Pay states, currency lock, paging, deleted accounts, attachments, small fixes).

Decision: The Spec carries all 17 changes (Requirements 2, 3, 7a, 13, 15, 16, 16a, 17, 23, 25a, 25b, 26, 29a, 29b, 33a–33c, 41, 43, 44, 46–48, 50; Technical Decisions 1, 3, 4, 8, 10; Testing Strategy 2, 6).

### L44

Status: current

Question: Owner addition to the account-deletion fix: what do rebuilt receipts show?

Answer: Rebuilding receipt PDFs must preserve the original receipt number, date and amounts, replace only the name with "Deleted user", and must not re-email the receipt.

Decision: Deleted people show as "Deleted user" on money records and rebuilt receipts; numbers, dates, amounts and methods stay; nothing is re-sent. Supersedes L30's "name replaced by the receipt number".

### L45

Status: current

Question: Owner addition: which Work Item comes first?

Answer: Make the server-side Gujarati PDF shaping prototype Work Item #1, to validate Cloud Functions memory and rendering on dev before building the rest of the money flows.

Decision: The first 2B-1 Work Item is the PDF rendering prototype on dev with the owner's shaping check; the receipt and report Work Items are blocked by it.
