# Pull request #358: feat(money): let families add a donation and help with processing fees

- **State:** merged
- **Opened:** 2026-12-11 by sookoonspace
- **Closed:** 2026-12-11
- **Merged:** 2026-12-11
- **Branch:** `feat/donations`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/358

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Stage 2B donations, Spec #321 Req 27, 28, 29, 29a, 29b, 30, 48; L4, L13, L40. Closes #331

## What families see
- **Donation step before Review**, when the event turns on its donation box. It shows the organizer's heading and note in English or Gujarati, suggested amounts, "Other amount" and "No, thank you". Nothing is pre-selected, and drafts keep the choice. The form sends it as `donation.pledged`.
- **Help with processing fees on Review**, a box that is never pre-ticked: "Add $X to help cover processing fees".
  - X is what Stripe's US card rate (2.9% + 30¢) takes from the fee plus the donation, so the event receives the whole total. This was the owner's decision on Dec 11, 2026.
  - It shows only when the organizer switches it on and the event takes cards. With it off, the event absorbs card fees.
  - It is stored as a donation line (`donation.processingHelp`). No fee ever depends on the payment method.
- **Review totals:** "Fee $300 · Donation $51 · Total $351". One payment covers both, fee first.
- **My registration:**
  - The donation and the help with processing fees each get their own line, showing what has arrived.
  - When the fee is paid but the donation isn't, it shows "Donation not yet sent: $N" with Pay, and the status stays Paid.
  - **Change donation** (or **Give a donation**) opens `DonationSheet`, which works through the new `setDonation`.

## Server
- `functions/src/money/donation.ts`:
  - `readDonation` checks the form's donation in `submitRegistration` and `submitCompletion`.
  - `setDonation` serves the contact or a linked adult. It sets the donation still to send, where 0 removes it, and works out help with processing fees again. It expires any open payment page first (`closePage`; a page already paid refuses with `paymentProcessing`), and logs `donationChanged` without amounts.
- `processingHelpFor` is pure and written twice (`state.ts`, `money_state.dart`). It runs the shared `processingHelp` cases in `money_state_cases.json`.
- Amounts stay visible only to money.read and the family (Req 48).

## Tests
- Server: `functions/test/money/donation.test.ts` (22 tests) and a completion case in `groupFees.test.ts`. The full suite has 126 suites and 2,240 tests, all passing.
- App: domain tests in `registration_form_test.dart` and `money_state_test.dart`, plus `test/journeys/donation_journey_test.dart` (18 tests). The journeys cover the step, the box, Review, registering with a donation and paying by card, Change donation, offline, and 320 px at 200% text in dark mode in English and Gujarati.
- Full suite: 2,235 tests passing. `flutter analyze`, `custom_lint`, cspell and the naming guardrail all pass.
- The Gujarati review PDF has been rebuilt.

No convention scenario finishes with this PR. C-20 needs the Money screen (#337), and D-15 needs receipts (#332).

The commit also includes the GitHub mirror of #330 and PR #357.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
