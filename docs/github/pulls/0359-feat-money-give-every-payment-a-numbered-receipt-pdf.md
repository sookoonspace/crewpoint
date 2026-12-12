# Pull request #359: feat(money): give every payment a numbered receipt PDF

- **State:** merged
- **Opened:** 2026-12-12 by sookoonspace
- **Closed:** 2026-12-12
- **Merged:** 2026-12-12
- **Branch:** `feat/receipts`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/359

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #332

## What families and Finance get
- Every payment (card, a confirmed Zelle or check report, or cash and checks Finance records) gets a receipt number, unique within the event and starting with the organizer's prefix, for example `DGC-2027-0042`. The number is taken in the same transaction that records the payment and is never reused, even if the prefix changes.
- The receipt is a PDF in the group's language. It shows the organization's legal name, address and EIN; the number and date; the group and contact; the fee person by person with their age band; the donation as its own line; the method and reference ("Check #1043", "Zelle from Amit", Card); the amount paid, the balance due and the refund policy in one line.
- **501(c)(3) organizers:** the donation line carries the legal name, EIN, date and the no-goods-or-services statement, and the fee line says "Registration fee: not tax-deductible." A Gujarati receipt keeps this wording in English beside the Gujarati. Amounts are written the same way in both languages.
- **Email:** the contact gets the receipt once, with the PDF attached (`paymentReceipt`, in English and Gujarati). The email itself shows no amounts.
- **Download receipt:** the button sits under each payment on My registration and in the group's money history for Finance.

## How it works
- **Numbering:** `readMoneyContext` now also reads the receipt counter and the prefix. `writeMoney` numbers every `payment` and `refund` ledger entry, stores `receiptNumber` on the entry and creates `receipts/{number}`, which keeps the amounts and fee exactly as they were at that moment. It refuses a payment or refund entry when the counter is missing.
- **PDF and email:** `onReceiptIssued` (1 GiB) runs `issueReceipt`, which builds the view, prints `receiptHtml` through `renderPdf` from #324, stores the PDF and queues the email. The outbox record and the receipt's `emailId` are written in one transaction.
- **Downloads:** `getReceipt` (1 GiB) serves the group's contact, its linked adults and money.read. When the PDF is missing or failed, it makes it first, without emailing.
- **Attachments on the outbox:** messages now carry `attachments: [{path, filename}]`. The send step reads each file from Storage and sends it to Resend as base64; a missing file fails the message rather than sending it without the PDF.
- **Rules:** receipt PDFs are readable by the group's adults (through the file's `groupId` metadata) and by money.read, and nobody writes them. The old expense-photo rule on the same `receipts/` folder now never covers a `.pdf`. `receipts/{number}` documents in Firestore are readable with money.read only.
- **Refund receipts** are built and numbered the same way. Refunds themselves come with #333.

## Tests
- Functions: 129 suites, 2,290 tests passing (`npm test`). New suites:
  - `receiptHtml.test.ts`: English and Gujarati receipts contain every required line, plus a real-Chrome render that fits on one page with Gujarati fonts embedded.
  - `receipts.test.ts`: numbering, a repeated payment taking no number, the PDF in Storage, the email with its attachment through `MockTransport`, and who `getReceipt` serves.
  - `receiptRules.test.ts`: Storage and Firestore rules for each preset role.
  - `roleMatrix.test.ts`: now covers receipts.
- Acceptance: C-03 and C-07 now pass and join the protected list; Z-06 is partial (the wording is tested; your approval and 7-year record keeping in #338 are still open). The acceptance suite now also starts the Storage emulator. The report is regenerated.
- Flutter: 2,240 tests passing. `receipts_journey_test.dart` covers download, offline, failure and retry, 320 px at 200% text in dark mode and Gujarati, and Finance's download. `flutter analyze`, `custom_lint`, cspell, the naming guardrail and the Gujarati checks are all clean.
- The Gujarati review PDF is rebuilt with a new Part 5 for the receipt words (now 1,259 items).

## Still yours
- Check a Gujarati receipt on your phone once this is on dev.
- Approve the tax wording (Z-06).

Both are on the to-do list. Payments recorded before this change have no receipt.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
