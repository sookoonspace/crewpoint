# CrewPoint — Cloud Functions Deployment Guide

Living document for deploying and managing Firebase Cloud Functions across all 3 flavors.

**Last updated**: 2026-04-28

> **Sibling concern**: Hosting deploys are independent of Cloud Functions
> deploys. `firebase deploy --only functions` and `firebase deploy --only hosting:<target>`
> can run in either order; neither blocks the other. Web hosting setup
> (custom domain, CORS, Apple sign-in domain verification, rollback) is
> documented in **[web-hosting-guide.md](./web-hosting-guide.md)**.

---

## 1. Prerequisites

- **Node.js 22+** — [Download](https://nodejs.org/) (check with `node --version`)
- **Firebase CLI** — `npm install -g firebase-tools` (check with `firebase --version`)
- **gcloud CLI** — [Install](https://cloud.google.com/sdk/docs/install) (needed for IAM setup)
- **Firebase login** — `firebase login`
- **Project access** — You must be a project owner/editor on all 3 Firebase projects

---

## 2. First-Time Setup (Per Project)

Each Firebase project needs IAM roles configured before deploying functions. Do this once per project.

### 2.1 Enable Required APIs

```bash
# Replace PROJECT_ID with crewpoint-dev, crewpoint-stg, or crewpoint-prod
gcloud services enable cloudbuild.googleapis.com --project=PROJECT_ID
gcloud services enable cloudfunctions.googleapis.com --project=PROJECT_ID
gcloud services enable artifactregistry.googleapis.com --project=PROJECT_ID
```

### 2.2 Grant IAM Roles

Get your project number (visible in Firebase Console → Project Settings → General):

```bash
# For crewpoint-dev (project number: 711822236757)
gcloud projects add-iam-policy-binding crewpoint-dev \
  --member="serviceAccount:711822236757@cloudbuild.gserviceaccount.com" \
  --role="roles/cloudbuild.builds.builder"

gcloud projects add-iam-policy-binding crewpoint-dev \
  --member="serviceAccount:711822236757-compute@developer.gserviceaccount.com" \
  --role="roles/cloudfunctions.developer"
```

Repeat for staging and production with their respective project numbers:

```bash
# For crewpoint-stg (project number: 715030987637)
gcloud projects add-iam-policy-binding crewpoint-stg \
  --member="serviceAccount:715030987637@cloudbuild.gserviceaccount.com" \
  --role="roles/cloudbuild.builds.builder"

gcloud projects add-iam-policy-binding crewpoint-stg \
  --member="serviceAccount:715030987637-compute@developer.gserviceaccount.com" \
  --role="roles/cloudfunctions.developer"

# For crewpoint-prod (project number: 394956084700)
gcloud projects add-iam-policy-binding crewpoint-prod \
  --member="serviceAccount:394956084700@cloudbuild.gserviceaccount.com" \
  --role="roles/cloudbuild.builds.builder"

gcloud projects add-iam-policy-binding crewpoint-prod \
  --member="serviceAccount:394956084700-compute@developer.gserviceaccount.com" \
  --role="roles/cloudfunctions.developer"
```

### 2.3 Install Dependencies

```bash
cd functions
npm install
cd ..
```

---

## 3. Deploying Functions

### 3.1 Build First

```bash
cd functions && npm run build && cd ..
```

### 3.2 Deploy Per Flavor

Functions must be deployed to each Firebase project separately:

```bash
# Development
firebase deploy --only functions --project crewpoint-dev

# Staging
firebase deploy --only functions --project crewpoint-stg

# Production
firebase deploy --only functions --project crewpoint-prod
```

### 3.3 Verify Deployment

After deploying, verify in the Firebase Console:

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select the project (e.g., crewpoint-dev)
3. Navigate to **Functions** tab
4. Confirm your function appears with status "Active"

Or via CLI:
```bash
firebase functions:list --project crewpoint-dev
```

---

## 4. Function Registry

All deployed Cloud Functions, kept up-to-date as features are added.

| Function | Trigger | Module | Description | Timeout | Added |
|----------|---------|--------|-------------|---------|-------|
| `deleteUserAccount` | HTTPS Callable | `account/` | Server-side account deletion: anonymizes shared data, transfers event ownership (to a Co-owner, or else the longest-standing Admin, or else the longest-standing member, Req 14b), deletes solo events, then participant data (Req 14a, `participants/accountData.ts`): linked records become unnamed entries keeping only age band, status, group and choice answers, with a server-only match key in `participantKeys` while the event has not ended; children they entered in their own group go unless another linked adult remains; group links, link requests and any member documents left go. Clears storage, removes Auth user | 120s | 2026-11-10 |
| `promoteToAdmin` | HTTPS Callable | `events/` | Needs `roles.manage` (Owner or Co-owner): promotes an event member to admin (arrayUnion into `adminIds`), swapping Participant for Admin on their member document and recalculating `permissions`. Requires target to already be a member. | 30s | 2026-04-25 |
| `demoteAdmin` | HTTPS Callable | `events/` | Needs `roles.manage`: removes admin role from an event member (arrayRemove from `adminIds`), and from their member document, leaving Participant if no role is left. Owner cannot be demoted. | 30s | 2026-04-25 |
| `markTaskComplete` | HTTPS Callable | `events/` | `tasks.manage`, the creator or the assignee transitions a task to `done`, stamping `completedAt` + `completedBy` server-side. Reserves a seam for future side effects (notifications, ledger hooks). | 30s | 2026-04-26 |
| `disputeSettlement` | HTTPS Callable | `events/` | Payer or payee rolls back a settlement: deletes the `isPayment` expense, replaces the chat notice with `kind: 'settlement_disputed'`. | 30s | 2026-04-27 |
| `createEvent` | HTTPS Callable | `events/` | The only way to create an event, with the caller as Owner, in `draft`, including the owner's member document. It takes a `templateId` (Req 62; default `blank`) and copies that system template into the event in the same transaction: modules, labels, settings (attendance policy, categories, expense access), `templateVersion`, the template's field documents and renamed roles. Templates are read from `functions/templates/`, copied from the app's `assets/templates/` by `npm run gen:templates`. Membership never comes from the client. Safe to retry. | 30s | 2026-11-03 |
| `onEventStatusScheduled` | Scheduled (every 15 minutes) | `events/` | Moves events to `live` at their start time and `ended` after their end time, in the event's time zone. A time that passed before a change by hand does not count. | 60s | 2026-11-04 |
| `changeEventCurrency` | HTTPS Callable | `events/` | `event.manage` changes an event's currency. Refused with `failed-precondition` and `details.reason: "moneyExists"` once the event has prices (a $0 price included) or any expense, ledger entry, payment report or receipt (Spec #321 Req 3), which rules cannot check. Safe to retry. | 30s | 2026-12-08 |
| `saveMoneySettings` | HTTPS Callable | `money/` | Spec #321 Req 44 (#325): `money.refund` saves `settings.money` (prices, ways to pay with Zelle and check details, processing-fee help, "Payment needed to confirm", pay-by date, part payments, donation box, refund policy, receipt details), checked by `parseMoneySettings` against the event's categories and sessions (`invalid-argument`, `reason: "invalid"`), refused outside the money currencies (`currencyUnsupported`) and, for turning on "Payment needed to confirm", without a Ready Stripe account (`stripeNotReady`). Logged in `settingsLog`; the same settings again record nothing. | 30s | 2026-12-08 |
| `quoteFee` | HTTPS Callable | `money/` | Spec #321 Req 13 (#326): for a signed-in visitor, by slug, the fee the server would store for the form as typed (the same payload as `submitRegistration`/`updateRegistration`, with `completeRegistrationId` when completing), keeping the caller's stored lines when editing or completing. Writes nothing; `{fee: null}` without prices; answers that don't check out are `invalid-argument` as on Submit. | 30s | 2026-12-08 |
| `recordPayment` | HTTPS Callable | `money/` | Spec #321 Req 22 (#327): `money.record` records cash or a check (a check's number required) as a ledger payment through `writeMoney`, fee first, donation last; one entry per `idempotencyKey`. Refusals `invalid`, `notPriced`, `wrongStatus`. | 30s | 2026-12-09 |
| `adjustFee` | HTTPS Callable | `money/` | Spec #321 Req 10 (#327): `money.record` changes one group's fee by an amount with a reason, kept through every repricing. | 30s | 2026-12-09 |
| `setNoFee` | HTTPS Callable | `money/` | Spec #321 Req 10 (#327): `money.record` marks a group No fee, or owing its fee again. | 30s | 2026-12-09 |
| `applyNewPrices` | HTTPS Callable | `money/` | Spec #321 Req 9 (#327): `money.refund` prices up to 50 chosen registrations by today's rules, each person at their own pricing date; unchanged fees record nothing. | 120s | 2026-12-09 |
| `reportPayment` | HTTPS Callable | `money/` | Spec #321 Req 20 (#328): the contact or a linked adult, by slug, reports Zelle (amount, date, optional sender) or a mailed check (amount, date, number) as a pending `paymentReports/{id}` (ID from the `idempotencyKey`); its fee part goes to `pending`, never paid. Refuses $0 or less, more than 10 times the amount to pay and future dates (`invalid`), and groups not owing (`wrongStatus`, `notPriced`, `notRegistered`). | 30s | 2026-12-09 |
| `confirmPaymentReport` | HTTPS Callable | `money/` | Spec #321 Req 21 (#328): `money.record` confirms a pending report with the amount actually received and optional donation part, as a ledger payment keyed `report:{id}`; a repeat records nothing. | 30s | 2026-12-09 |
| `rejectPaymentReport` | HTTPS Callable | `money/` | Spec #321 Req 21 (#328): `money.record` rejects a pending report with a reason; its pending money goes and the contact is emailed `paymentReportRejected` in their language. | 30s | 2026-12-09 |
| `saveCategories` | HTTPS Callable | `participants/` | #351: `event.manage` changes the event's age groups (the only writer of `settings.categories`). `preview: true` returns who would move (`planCategoryMoves`), counts by old and new age group, people without a birth date, `priced` and `canUpdateFees`. `existing: "move"` gives moved people their new `categoryId`, `isChild` and missing waivers; `fees: "keep"` updates their stored fee lines' age group with the amount kept, `fees: "update"` (money.refund, else `feesNeedRefund`) lets re-pricing follow. Logged in `settingsLog` and each moved group's `changes`. | 300s | 2026-12-09 |
| `startStripeOnboarding` | HTTPS Callable | `money/` | Spec #321 Req 5 (#329): the Owner (`event.transfer`) connects the event's Stripe account: a Standard account tagged with the event and project the first time (else retrieved), `moneyAccount/current` updated, and Stripe's onboarding link returned (`url: null` when Ready). Needs `STRIPE_SECRET_KEY`. Refusals `currencyUnsupported`, `stripeUnavailable`. | 60s | 2026-12-09 |
| `disconnectStripe` | HTTPS Callable | `money/` | Spec #321 Req 5 (#329): the Owner stops CrewPoint using the account: Not connected, "Payment needed to confirm" off, Owner and Finance alerted. Nothing changes in Stripe. | 30s | 2026-12-09 |
| `stripeWebhook` | HTTPS | `money/` | Spec #321 TD 4 (#329): Stripe's Connect events, signature checked with `STRIPE_WEBHOOK_SECRET` (400 otherwise); other projects' and unknown events ignored; each applied event recorded in `providerEvents` in the same transaction. Handles `account.updated`, `account.application.deauthorized`, and (#330) `checkout.session.completed` (one card payment per page, fee first) and `checkout.session.expired` (closes the page, records nothing). | 60s | 2026-12-10 |
| `startCheckout` | HTTPS Callable | `money/` | Spec #321 Req 16-19 (#330): the contact or a linked adult opens a Stripe Checkout page on the event's account for the Amount to pay or another amount at or above the minimum; an open page is reused while amount and items are unchanged, else expired and replaced; concurrent taps get one page. Needs `STRIPE_SECRET_KEY`. Refusals `notRegistered`, `wrongStatus`, `notPriced`, `cardUnavailable`, `nothingDue`, `tooMuch`, `partsOff`, `belowMinimum`, `paymentProcessing`, `stripeUnavailable`. | 60s | 2026-12-10 |
| `setDonation` | HTTPS Callable | `money/` | Spec #321 Req 29, 29b (#331): the contact or a linked adult changes, removes (0) or adds to the donation still to send, with help with processing fees worked out again; expires an open payment page first; logs `donationChanged` without amounts. Needs `STRIPE_SECRET_KEY`. Refusals `invalid`, `notRegistered`, `wrongStatus`, `notPriced`, `donationOff`, `paymentProcessing`, `stripeUnavailable`. | 60s | 2026-12-11 |
| `onReceiptIssued` | Firestore trigger (`events/{eventId}/receipts/{number}` created) | `money/` | Spec #321 Req 37-40 (#332): makes the receipt's PDF in the group's language (`renderPdf`, 1 GiB), stores it at `events/{eventId}/receipts/{number}.pdf` and queues `paymentReceipt` or `refundReceipt` to the contact once, the PDF attached by its path. Not retried; a failure leaves the receipt `failed` and `getReceipt` makes it when asked. | 120s | 2026-12-11 |
| `getReceipt` | HTTPS Callable | `money/` | Spec #321 Req 37 (#332): a receipt's PDF (base64) by `slug` or `eventId` and `number`, for the group's contact or a linked adult, else money.read; makes the PDF first when missing, without emailing (1 GiB). Refusals `invalid`, `notFound`, `notAllowed`. | 60s | 2026-12-11 |
| `issueRefund` | HTTPS Callable | `money/` | Spec #321 Req 33 (#333): money.refund refunds a registration, full or part: card to the original card through Stripe (`createRefund` on the event's account, newest card payment first), or cash, check or Zelle recorded with a reference; optional `donationPart`. One `refund` ledger entry (a numbered refund receipt follows), closes an open refund request. Uses `STRIPE_SECRET_KEY`. Refusals `invalid`, `notPaid`, `tooMuch`, `cardTooMuch`, `refundInProgress`, `stripeUnavailable`. | 60s | 2026-12-12 |
| `dismissRefundRequest` | HTTPS Callable | `money/` | Spec #321 Req 33c (#333): money.refund closes a cancellation's refund request with a reason. Refusal `noRequest`. | 30s | 2026-12-12 |
| `getRefundsDue` | HTTPS Callable | `money/` | Spec #321 Req 33c, 35 (#333): money.read lists every registration with a refund due or an open request (`refundOwed`), largest first, and whether the event was cancelled. | 60s | 2026-12-12 |
| `cancelEvent` | HTTPS Callable | `registration/` | Spec #321 Req 35 (#333): the Owner (`event.transfer`) cancels the event: `ended` with `cancelled`, every registration cancelled with a full refund request when paid, places cleared, payment pages closed, families emailed `eventCancelled`. Nothing is refunded. Safe to run again. | 540s | 2026-12-12 |
| `onFeePeopleWritten` | Firestore trigger (participants write) | `money/` | Spec #321 Req 9, 11 (#326): when a person's group, category, status or sign-ups change in a priced event, works the group's fee out again (`priceGroupNow`), creating the quiet `added_{groupId}` registration for a group added by hand or imported; skips RSVP groups and cancelled registrations; writes only when the fee changed. | 60s | 2026-12-08 |
| `onPricesSet` | Firestore trigger (event update) | `money/` | Spec #321 Req 11 (#326): an event's first prices price every group already in it, five at a time. | 540s | 2026-12-08 |
| `getEventPage` / `eventPageHtml` (change) | — | `registration/` | Spec #321 Req 12, 15 (#325, #326): the public view adds `waysToPay` and `price` (currency, prices, categories with ages); the first page shows the English price summary (`priceSummaryEn`). Never payment details or anyone's money. | — | 2026-12-08 |
| `setMemberRoles` | HTTPS Callable | `events/` | A `roles.manage` holder replaces a member's roles. Recalculates `permissions` and keeps `adminIds` in step. The Owner role moves only by transfer, and a draft keeps only admin-level members. | 30s | 2026-11-06 |
| `saveEventRole` | HTTPS Callable | `events/` | A `roles.manage` holder saves an event's own version of a preset, or a custom role, in `events/{id}/roles/{roleId}`, and recalculates everyone holding it. The Owner role cannot be edited. | 60s | 2026-11-06 |
| `deleteEventRole` | HTTPS Callable | `events/` | A `roles.manage` holder removes an event's own version of a role. A preset goes back to its built-in permissions and its holders are recalculated. A custom role is deleted only while nobody holds it. | 60s | 2026-11-06 |
| `generateInviteCode` | HTTPS Callable | `events/` | For apps from before #238 only, which showed one invite per event. `members.manage` gets the newest usable invite link for many joins (or a new Participant link), which carries a role (`roleId`) and an expiry (Req 47, 56). Any other role also needs `roles.manage`, and nobody is invited as Owner. A different role or `rotate: true` turns that link off and makes a new one (rotating keeps the role and expiry). `expiresAt` (ms, 5 minutes to 400 days) sets the expiry and keeps the code. Never deletes or changes the event's other links. Returns `{code, roleId, expiresAt}`. One transaction. | 30s | 2026-11-22 |
| `createInviteLink` | HTTPS Callable | `events/` | Spec #233 Req 15 (#238): `members.manage` makes another member invite link with `roleId` (Participant by default; any other role needs `roles.manage`, never Owner), `expiresAt` (ms, 5 minutes to 400 days; default 24 hours on Blank and Party, else until the event starts) and `singleUse`. Refused for a draft, ended or archived event. Returns the link as `listInviteLinks` does. | 30s | 2026-11-22 |
| `updateInviteLink` | HTTPS Callable | `events/` | #238: `members.manage` turns one link off for good (`turnOff: true`) or gives it a new `expiresAt`, keeping the code; a new expiry on a link into a role other than Participant needs `roles.manage`, and a turned-off or used link cannot be extended. The code must belong to `eventId`. | 30s | 2026-11-22 |
| `listInviteLinks` | HTTPS Callable | `events/` | #238: `members.manage` reads the event's invite links, newest first, at most 100: `{code, roleId, expiresAt, singleUse, uses, usedAt, turnedOffAt, createdAt, state}`, `state` being `active`, `used`, `expired` or `off` (`inviteState.ts`). | 30s | 2026-11-22 |
| `saveRegistrationSettings` | HTTPS Callable | `registration/` | Spec #233 Req 8, 16-19, 60, 67 (#239): `event.manage` saves `settings.registration` (mode, deadline, review, extra guests, sections, blocks, question conditions one level deep, after-registration note and its replacement, registration role holding only self-service permissions, offer hours) and the event's `capacity`, checked against its fields, categories and roles (`registration/settings.ts`), logged in `settingsLog`. Keeps the slug; the same settings again record nothing. | 30s | 2026-11-23 |
| `claimEventSlug` | HTTPS Callable | `registration/` | Spec #233 Req 11 (#239): `event.manage` claims the event's link name (lower-case letters, numbers and hyphens, 3 to 40, not reserved) in `eventSlugs/{slug}`, releasing the old one, or releases it with `slug: null`. Another event's name is `already-exists` with `details.reason: "taken"`; a bad one `invalid-argument` with `reason: "invalid"`. `deleteEvent` releases it. | 30s | 2026-11-23 |
| `getEventPage` | HTTPS Callable | `registration/` | Spec #233 Req 10, 13a, 14 (#240): the public event page by slug, for anyone signed in or not. Returns only public fields (`publicEvent.ts`): title, description, dates, time zone, venues, what's included, deadline, mode, whether places remain (never a number), whether there is a cover, labels. Never the event ID, people or money. A draft is `{state: "notOpen"}`; ended, archived or past the deadline is `closed`. **App Check enforced** (not under emulators); about 60 opens a minute per address (`rateLimits`), else `resource-exhausted` with `reason: "rateLimited"`. | 15s | 2026-11-23 |
| `eventPageHtml` | HTTPS (onRequest) | `registration/` | Req 69 (#240): Hosting rewrites `/e/**` here. `/e/:slug` renders a small first page (title, dates, place, Register, link-preview tags) that loads the Flutter app; `/e/:slug/cover.jpg` streams the cover for previews (never a draft's); other paths get the plain app shell. Edge-cached 60 s. Deploy before Hosting. | 15s | 2026-11-23 |
| `sendSignInLink` | HTTPS Callable | `account/` | Spec #233 Req 12 (#241): Register's email sign-in. No account needed; **App Check enforced** (not under emulators); about 10 links an hour per address and 5 per email, else `resource-exhausted` with `reason: "rateLimited"`. Makes Firebase's email sign-in link with `linkDomain` set to the project's Hosting domain, continuing to `/auth/link?to=<returnTo>` (`/join/`, `/e/` or `/r/` only, else `/`), and queues the `signInLink` email in the visitor's language. | 30s | 2026-11-24 |
| `renderPdfPrototype` | HTTPS (onRequest), private | `pdf/` | Spec #321 Req 54 (#324): the server PDF prototype. Renders an English and a Gujarati sample receipt and a sample finance report with headless Chromium (`renderPdf`, `@sparticuz/chromium`, bundled Noto Sans Gujarati and Inter), saves them to Storage under `pdfPrototype/` and returns timings and peak memory. `invoker: private`; 404 outside `crewpoint-dev` and `demo-` projects. 1 GiB (peak 637 MiB on dev), 1 CPU, one at a time, one instance; about 8 to 10 s cold, 2 s warm for all three. `docs/ops/pdf-rendering.md`. | 60s | 2026-12-08 |
| `previewInvite` | HTTPS Callable | `events/` | A signed-in person opening `/join/:code` sees the event's title and start, the role the invite carries, and whether they can join: `open` with a `reason` (`draft`, `ended`, `archived`), `full`, `alreadyMember`. An unknown code is `not-found`; an expired, turned-off or used single-use link is `not-found` with `details.reason` (`expired`, `off`, `used`; #238). | 30s | 2026-11-22 |
| `joinEvent` | HTTPS Callable | `events/` | Joins with a code and applies the invite's role, falling back to Participant for older invites or a role since removed. Writes the member document and both arrays, keeps `adminIds` in step, and respects `memberLimit`. Reads the invite in its transaction (#238): an expired, turned-off or used single-use link is `not-found` with `details.reason`, each join adds to `uses`, and a single-use link records `usedBy` and `usedAt`. Expired invites are kept, not deleted. | 30s | 2026-11-22 |
| `saveCrew` | HTTPS Callable | `events/` | `members.manage` creates a crew or renames one in `events/{id}/crews/{crewId}`. | 30s | 2026-11-07 |
| `setCrewMembers` | HTTPS Callable | `events/` | `members.manage` sets exactly who is in a crew, adding or removing it from `crewIds` on member documents and keeping roles and permissions. Everyone must be a member. | 60s | 2026-11-07 |
| `deleteCrew` | HTTPS Callable | `events/` | `members.manage` deletes a crew, takes it off everyone in it, then clears `crewId` from its tasks in chunks. Safe to retry. | 120s | 2026-11-07 |
| `offerOwnership` | HTTPS Callable | `events/` | The Owner (`event.transfer`) offers ownership to anyone else in the event, in `events/{id}/ownership/offer`. Nothing changes until it is accepted, and a new offer replaces the old one. | 30s | 2026-11-07 |
| `acceptOwnership` | HTTPS Callable | `events/` | The person offered becomes Owner and the old owner becomes Co-owner, in one transaction, so there is always one Owner. Moves `creatorId` and `organizerId`, and keeps `adminIds` in step. Returning ownership is another offer. | 30s | 2026-11-07 |
| `cancelOwnershipOffer` | HTTPS Callable | `events/` | The Owner withdraws the offer, or the person offered declines it. | 30s | 2026-11-07 |
| `saveExpense` | HTTPS Callable | `events/` | A member other than Observer or Vendor adds an expense as its payer, or the payer or `money.record` edits it. Validates amounts, splits and members, and writes `involvedUids`. The only way to write a non-payment expense. | 30s | 2026-11-03 |
| `recordSettlement` | HTTPS Callable | `events/` | Payer records a payment. Writes the `isPayment` expense and its `settlement` chat notice together, with server-written text. The notice shows the amount only when everyone who can read chat can read every expense (Req 38f), or else says "Settled up". Safe to retry. | 30s | 2026-11-03 |
| `onUrgentMessageCreated` | Firestore-trigger v2 (`onDocumentCreated` on `events/{eid}/messages/{mid}`) | `events/` | Fans out an FCM push when an urgent (high-priority) chat message is created. Sends to members holding `chat.send` (Req 32), skips the sender, chunks tokens at 500 with `sendEachForMulticast`, prunes dead tokens via batched arrayRemove. `retry: false`. | 30s | 2026-04-28 |
| `saveGroup` | HTTPS Callable | `events/` | `participants.edit` creates a group of participants (a household, team or foursome) or renames one, in `events/{id}/groups/{groupId}` with `sortName` and `adultUids` (Req 40). | 30s | 2026-11-08 |
| `setGroupAdults` | HTTPS Callable | `events/` | `participants.edit` sets exactly which members are a group's linked adults. Copies the group into `groupIds` on their member documents and grants `group.editOwn` while they are in any group, so rules check own-group access with one member-document read (Req 26b). | 60s | 2026-11-08 |
| `deleteGroup` | HTTPS Callable | `events/` | `participants.edit` deletes an empty group, its private answers, and unlinks its adults. Refused while participants are in it. Safe to repeat. | 30s | 2026-11-08 |
| `onImportQueued` | Firestore-trigger v2 (`onDocumentWritten` on `events/{eid}/imports/{jobId}`) | `imports/` | Runs a queued roster import (Req 44a): reads `events/{eid}/imports/{jobId}.csv` from Storage, plans it with `plan.ts` (mapping, row checks, re-import matching on external ID or group plus name), and writes a report (`checked`), or applies it in chunks of 400 with `progress`, writing only mapped columns, then deletes the file (`done`). Claims the job in a transaction, so a job runs once. | 540s | 2026-11-08 |
| `cancelImportedGroups` | HTTPS Callable | `imports/` | `participants.import` confirms which groups a re-import listed as missing (Req 45): their people become `cancelled`, leaving counts, and the records are kept. | 60s | 2026-11-08 |
| `linkMyParticipants` | HTTPS Callable | `participants/` | The app calls it once a signed-in person's email is verified, or they signed in with a phone code (Req 46, Spec #233 Req 13). Finds participant records carrying that email or the token's `phone_number` (E.164) in their private details, or the match key of an unnamed entry a deleted account left (Req 14a), and decides with `decideLinks` in `linking.ts` (an email match and a phone match on two adults are two adults): exactly one adult links, making them a member with the Participant role unless they already are one, and a linked adult of that record's group only; two or more adults, or only children, open `events/{id}/linkRequests/{uid}` for an organizer. Never links on a name, an unverified email, a child, a draft for someone not yet in it, an ended event, or a full one. Safe to repeat. | 60s | 2026-11-21 |
| `resolveLinkRequest` | HTTPS Callable | `participants/` | Someone with `participants.edit` and `participants.readPrivate` settles a link request: links the person to one adult record from it, or to one of its groups when only children matched, or marks it not a match, so it is not asked again. | 30s | 2026-11-10 |
| `cleanupImports` | Scheduled (every 24 hours) | `imports/` | Deletes import files older than 7 days that no finished job removed (Req 44a). | 300s | 2026-11-08 |
| `setExpenseAccess` | HTTPS Callable | `events/` | `event.manage` chooses who reads every expense (Req 38): Everyone (Observers and Vendors only with `includeNonContributors`), Only people involved, or Selected roles and people. Saves `settings.expenseAccess`, logs the change in `settingsLog` with who and when, and recalculates `expenses.readAll` on every member document in transactions of 400. Safe to retry. | 120s | 2026-11-08 |
| `getMyBalance` | HTTPS Callable | `events/` | A member's own balance and the transfers that settle it, from every expense in the event, for someone who cannot read them all (Req 38c). Uses `ledger.ts`, which mirrors the app's `BalanceLedger`. | 30s | 2026-11-08 |
| `onMemberProfileSync` | Firestore-trigger v2 (`onDocumentWritten` on `events/{eid}/members/{uid}`) | `events/` | Someone joining gets `events/{eid}/profiles/{uid}`, a copy of their name, photo and payment handles from `users/{uid}`, which only people in the event can read (Req 37). Someone leaving keeps the name there, so older records still show it, and loses the handles. | 30s | 2026-11-08 |
| `onCountsInputWritten` | Firestore-trigger v2 (`onDocumentWritten` on `events/{eid}/{collection}/{docId}`) | `counts/` | A participant, group, session or field changed (other collections are ignored at once), so the event is queued in `countsQueue/{eid}` for counting (Req 52). | 60s | 2026-11-11 |
| `onCountsPrivateWritten` | Firestore-trigger v2 (`onDocumentWritten` on `events/{eid}/{collection}/{docId}/private/{id}`) | `counts/` | Private answers changed, so the event is queued for counting. | 60s | 2026-11-11 |
| `onCountsSettingsChanged` | Firestore-trigger v2 (`onDocumentUpdated` on `events/{eid}`) | `counts/` | The attendance policy or categories changed, so the event is queued for counting. | 60s | 2026-11-11 |
| `onCountsScheduled` | Scheduled (every 5 minutes) | `counts/` | Counts each queued event once with `computeStats` (`counts/stats.ts`, attendance from `schedule/attendance.ts`), private choice fields included, into `events/{eid}/stats/current` with `updatedAt`, then clears the queue entry unless it was queued again meanwhile. | 540s | 2026-11-11 |
| `recalculateCounts` | HTTPS Callable | `counts/` | "Recalculate now" on the counts screen; needs `counts.read`. | 120s | 2026-11-11 |
| `exportRoster` | HTTPS Callable | `counts/` | The event's active people as CSV (Req 53): name, group, category, arrival, departure and standard answers; with `includePrivate` (needs `participants.readPrivate`) also birth dates and private answers. Needs `reports.export` and `participants.read`. Cells are neutralised (`toCsv` in `imports/csv.ts`). | 120s | 2026-11-11 |
| `freezeCounts` | HTTPS Callable | `counts/` | Counts the event now and keeps the numbers in `events/{eid}/countFreezes/{id}` with `frozenAt`, `frozenBy` and an optional label (Req 54). Earlier freezes stay. Needs `reports.export`. | 120s | 2026-11-11 |
| `onChatMessageWritten` | Firestore-trigger v2 (`onDocumentWritten` on `events/{eid}/messages/{mid}`) | `chat/` | Keeps `events/{eid}/chatSummary/current` (count, latest message, last urgent message's time and sender) for the inbox (Req 57a), and moves the sender's `users/{uid}/chatReads/{eid}` (`lastReadAt`, `readCount`) past their own message. The text is copied as written, so it shows an amount only when the message does. `migrateToMembers.ts` builds missing summaries. | 60s | 2026-11-11 |
| `onMailQueued` | Firestore-trigger v2 (`onDocumentCreated` on `mailOutbox/{id}`, secret `RESEND_API_KEY`, no retry) | `mail/` | Sends each outbox message (Spec #233 Req 51): renders the template in the recipient's language with the event's words and no money, checks `serverConfig/mail` (outside `crewpoint-prod` only `allowedRecipients`; nothing until `deliveryEnabled` and `from` are set), sends through Resend, and records `sent`, `failed` or `notSent` with a `reason` on the message, which is its delivery log. Pushes alongside a sent email when asked (category `registration`). Under emulators and `demo-` projects the transport refuses (N-00). See `docs/ops/email.md`. | 60s | 2026-11-21 |
| `saveAsTemplate` | HTTPS Callable | `events/` | Keeps an event's configuration as the caller's own template in `users/{uid}/templates/{id}` (Req 65): modules, labels, attendance policy, categories, expense access by role (named people dropped), fields and changed roles. Never people, money, messages, dates, venues or the title. Needs `event.manage`; up to 50 per person. `createEvent` takes it as `savedTemplateId`, only for its owner. Deleted with the account. | 30s | 2026-11-11 |
| `onUserProfileSync` | Firestore-trigger v2 (`onDocumentWritten` on `users/{uid}`) | `events/` | A change to someone's name, photo or payment handles reaches their profile in every event they are in, and none they have left. Other changes write nothing. | 60s | 2026-11-08 |

Every callable and trigger checks the named permission through `requirePermission` / `readPermissions` in `functions/src/events/members.ts` (#66), falling back to the arrays only for an event with no member documents. Membership callables (`createEvent`, `joinEvent`, `removeEventMember`, `promoteToAdmin`, `demoteAdmin`, `setMemberRoles`, `deleteUserAccount`) write both the old arrays and `events/{id}/members/{uid}` until the arrays are removed, so rollback and verification stay accurate. The rollout is in `docs/ops/permissions-cutover.md`. Admin scripts for that cutover are `functions/scripts/migrateToMembers.ts` (dry run unless `--write`) and `functions/scripts/verifyMembers.ts`.

> **Note:** this table is incomplete — 16 functions are exported from
> `functions/src/index.ts` and only the rows above are documented. Treat
> `functions/src/index.ts` as the source of truth until the table is caught up.

### 4.1 Required Firestore Indexes

Collection-group queries do **not** work off the automatic single-field indexes. Every
one currently in the codebase, and the index that serves it:

| Query | Function | Index required |
|---|---|---|
| `collectionGroup('tasks').where('dueDate', '>=' / '<=')` | `onTaskDueScheduled` | `fieldOverrides` → `tasks.dueDate`, `COLLECTION_GROUP` ASC |
| `collectionGroup('private').where('notificationPrefs.dailyDigest', '==', true)` | `onDigestSummary` | `fieldOverrides` → `private.notificationPrefs.dailyDigest`, `COLLECTION_GROUP` ASC |
| `collectionGroup('tasks').where('assigneeId','==').where('status','!=')` | `onDigestSummary` | composite → `tasks` (`assigneeId` ASC, `status` ASC), `COLLECTION_GROUP` |
| `collectionGroup('expenses').where('payerId','!=')` | `onDigestSummary` | `fieldOverrides` → `expenses.payerId`, `COLLECTION_GROUP` ASC |
| `collectionGroup('members').where('uid','==')` | the app's "My events" (#66), `onUserProfileSync` | `fieldOverrides` → `members.uid`, `COLLECTION_GROUP` ASC |
| `collectionGroup('profiles').where('uid','==')` | `deleteUserAccount` (Req 37) | `fieldOverrides` → `profiles.uid`, `COLLECTION_GROUP` ASC |
| `collectionGroup('private').where('email','==')` | `linkMyParticipants` (Req 46) | `fieldOverrides` → `private.email`, `COLLECTION_GROUP` ASC |
| `collectionGroup('participantKeys').where('emailKey','==')` | `linkMyParticipants` (Req 14a) | `fieldOverrides` → `participantKeys.emailKey`, `COLLECTION_GROUP` ASC |
| `collectionGroup('private').where('phone','==')` | `linkMyParticipants` (Spec #233 Req 13) | `fieldOverrides` → `private.phone`, `COLLECTION_GROUP` ASC |
| `collectionGroup('participantKeys').where('phoneKey','==')` | `linkMyParticipants` (Spec #233 Req 13) | `fieldOverrides` → `participantKeys.phoneKey`, `COLLECTION_GROUP` ASC |
| `collectionGroup('participants').where('uid','==')` | `deleteUserAccount` (Req 14a) | `fieldOverrides` → `participants.uid`, `COLLECTION_GROUP` ASC |
| `collectionGroup('groups').where('adultUids','array-contains')` | `deleteUserAccount` (Req 14a) | `fieldOverrides` → `groups.adultUids`, `COLLECTION_GROUP` CONTAINS |
| `collectionGroup('linkRequests').where('uid','==')` | `deleteUserAccount` (Req 14a) | `fieldOverrides` → `linkRequests.uid`, `COLLECTION_GROUP` ASC |

The last three all sit inside `onDigestSummary`. The `private` query runs first, so while
it was failing the other two had never executed — fixing only the reported index would
have moved the failure rather than removed it.

All four are declared in `firestore.indexes.json`. See Step 4 of Section 5 for the
`fieldOverrides` replacement caveat before editing that file.

---

## 5. Adding a New Function

### Step 1: Create the Function File

Create a new TypeScript file in the appropriate feature directory:

```
functions/src/{feature}/{functionName}.ts
```

Example: `functions/src/notifications/sendPushNotification.ts`

### Step 2: Write the Function

Use Firebase Functions v2 (2nd gen) syntax:

```typescript
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {logger} from "firebase-functions/v2";
// firebase-admin 14 removed the legacy `admin.*` namespace. Import the
// modular entry point you need instead — `getFirestore` from
// "firebase-admin/firestore", `getAuth` from "firebase-admin/auth", etc.

export const myFunction = onCall(
  {timeoutSeconds: 60, memory: "256MiB"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Must be signed in.");
    }
    // Your logic here
    logger.info("Function executed", {uid: request.auth.uid});
    return {success: true};
  }
);
```

### Step 3: Export from index.ts

Add the export to `functions/src/index.ts`:

```typescript
export {myFunction} from "./{feature}/{functionName}";
```

### Step 4: Declare Any Indexes the Query Needs

**If the function runs a `collectionGroup()` query, it needs an index declared by hand
in `firestore.indexes.json` — and the emulator will not tell you.**

The Firestore emulator serves collection-group queries without requiring the index, so
`npm test` passes against queries that cannot run in production. **Emulator-green is not
index-safe.** This is not hypothetical: `onTaskDueScheduled` and `onDigestSummary` both
failed on *every* run in `crewpoint-dev` for over a month before anyone noticed, because
a scheduled trigger that throws has no user-visible surface (see #36).

Automatic single-field indexes are `COLLECTION` scope only. A collection-group query
therefore needs either:

- a **`fieldOverrides` entry** adding `COLLECTION_GROUP` scope, for a single-field
  filter or range; or
- a **composite index** with `"queryScope": "COLLECTION_GROUP"`, for multi-field filters.

⚠️ A `fieldOverrides` entry **replaces** the automatic index configuration for that
field. Always carry the three default `COLLECTION`-scope entries (`ASCENDING`,
`DESCENDING`, `CONTAINS`) alongside the new `COLLECTION_GROUP` entry, or you will
silently delete indexes that existing queries depend on:

```jsonc
{
  "collectionGroup": "tasks",
  "fieldPath": "dueDate",
  "ttl": false,
  "indexes": [
    {"order": "ASCENDING",     "queryScope": "COLLECTION"},
    {"order": "DESCENDING",    "queryScope": "COLLECTION"},
    {"arrayConfig": "CONTAINS","queryScope": "COLLECTION"},
    {"order": "ASCENDING",     "queryScope": "COLLECTION_GROUP"}  // <- the addition
  ]
}
```

Deploy indexes separately from code, and to **every** environment — index state does not
travel with the function:

```bash
firebase deploy --only firestore:indexes --project crewpoint-dev
```

Verify what a project actually has with `firebase firestore:indexes --project <id>`.
Note that `firebase functions:log` cannot be relied on to confirm a recent invocation;
check for the resulting Firestore write instead.

### Step 5: Build and Deploy

```bash
cd functions && npm run build && cd ..
firebase deploy --only functions --project crewpoint-dev
```

### Step 6: Update This Guide

Add a row to the Function Registry table in Section 4.

---

## 6. Updating Existing Functions

1. Edit the function code in `functions/src/{feature}/{name}.ts`
2. Build: `cd functions && npm run build && cd ..`
3. Deploy: `firebase deploy --only functions --project crewpoint-dev`

**Zero downtime**: 2nd gen functions deploy as new revisions. Traffic shifts automatically after the new version is healthy.

---

## 7. Rollback

### Via Firebase Console

1. Go to **Cloud Functions** in Google Cloud Console (not Firebase Console)
2. Click the function name
3. Go to **Revisions** tab
4. Route traffic to a previous revision

### Via Code

Revert the code change in git and redeploy:

```bash
git revert HEAD
cd functions && npm run build && cd ..
firebase deploy --only functions --project crewpoint-dev
```

---

## 8. Local Testing with Emulators

### Start the Emulator Suite

```bash
firebase emulators:start --project crewpoint-dev
```

This starts emulators for Functions, Firestore, Auth, and Storage.

### Point Flutter App at Emulators

Add this to your Flutter app's `main.dart` (development only):

```dart
// Only for local testing — remove before production
FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);
FirebaseAuth.instance.useAuthEmulator('localhost', 9099);
FirebaseFunctions.instance.useFunctionsEmulator('localhost', 5001);
FirebaseStorage.instance.useStorageEmulator('localhost', 9199);
```

### Test a Callable Function

```bash
firebase functions:shell --project crewpoint-dev
> deleteUserAccount({})
```

---

## 9. Monitoring

### View Logs

```bash
# Recent logs
firebase functions:log --project crewpoint-dev

# Follow logs in real-time
firebase functions:log --project crewpoint-dev --follow

# Filter by function
firebase functions:log --project crewpoint-dev --only deleteUserAccount
```

### Cloud Console Dashboard

For advanced monitoring (latency, error rates, invocation counts):

1. Go to [Cloud Console](https://console.cloud.google.com)
2. Select the project
3. Navigate to **Cloud Functions** → click function name → **Metrics** tab

---

## 10. Troubleshooting

| Issue | Cause | Fix |
|-------|-------|-----|
| `PERMISSION_DENIED` during deploy | Missing IAM roles on build service account | Run the `gcloud projects add-iam-policy-binding` commands from Section 2.2 |
| `Runtime Node.js X was decommissioned` | Outdated Node version in `package.json` | Update `"engines": { "node": "22" }` in `functions/package.json` |
| Function timeout | Operation exceeds configured timeout | Increase `timeoutSeconds` in function config (max 540s for 2nd gen) |
| `RESOURCE_EXHAUSTED` / batch limit | More than 500 Firestore operations in one batch | Use `commitInChunks()` from `utils/batch.ts` — processes in sequential 500-doc batches |
| `MODULE_NOT_FOUND` after deploy | Build not run before deploy | Run `cd functions && npm run build` before deploying |
| Memory exceeded | Function processing too much data | Increase `memory` in function config (e.g., `"512MiB"`, `"1GiB"`) |
| Emulator won't start | Port conflict | Kill processes on ports 8080, 9099, 5001, 9199 or change ports in `firebase.json` |
| `UNAUTHENTICATED` error from client | User not signed in when calling function | Ensure `FirebaseAuth.instance.currentUser` is not null before calling |

---

## 11. Project Structure

```
functions/
  src/
    index.ts              ← Export hub (imports from feature modules)
    account/
      deleteUserAccount.ts ← Account deletion logic
    utils/
      batch.ts            ← Shared chunked batch helper
    notifications/        ← Future: push notifications
    events/               ← Future: event lifecycle triggers
  package.json
  tsconfig.json
  lib/                    ← Compiled JS output (gitignored)
  node_modules/           ← Dependencies (gitignored)
```

**Convention**: One function per file, grouped by feature directory. `index.ts` only imports and re-exports.
