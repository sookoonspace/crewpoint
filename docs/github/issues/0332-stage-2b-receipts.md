# Issue #332: Stage 2B: Receipts

- **State:** closed
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-12
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/332

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
Numbered payment and refund receipts with the organizer's prefix, English and Gujarati HTML templates with the 501(c)(3) wording, PDFs rendered by the renderer from #324 and stored, Download receipt on My registration, and emails with the PDF attached.

## Required context
- Spec #321 Requirements 37–40; Technical Decisions 1 (`receipts`), 7, 8; L14, L21, L22, L41, L43.
- `OutgoingEmail` (`functions/src/mail/transport.ts`) gains `attachments`; the outbox message names them by Storage path (`attachments: [{path, filename}]`), never storing bytes.
- Templates `paymentReceipt` and `refundReceipt` in `functions/src/mail/templates/{en,gu}.json` (placeholders test).

## Acceptance criteria
- [ ] Every confirmed payment and refund gets the next number from `moneyTally.nextReceipt` in the same transaction (for example DGC-2027-0042), unique within the event, never reused.
- [ ] The receipt shows the organizer's legal name, address and EIN when entered; number and date; group and contact names; fee lines by person and age band; the donation line; method and reference ("Check #1043"); amount paid and balance due; the refund policy in one line.
- [ ] Fee and donation are separate lines; for a 501(c)(3) organizer the donation line carries the legal name, EIN, date and the no-goods-or-services statement, and the fee line says it is a registration fee and not tax-deductible; a Gujarati receipt keeps the English tax wording beside the Gujarati; amounts identical in both.
- [ ] The PDF is stored at `events/{eventId}/receipts/{number}.pdf` (contact, linked adults and money.read read it), attached to the receipt email in the group's language, and downloadable from My registration (`getReceipt`).
- [ ] Tests: receipt HTML for English and Gujarati fixtures contains every required line; email attachment path through the outbox with `MockTransport`; Storage rules; acceptance tests C-07 and Z-06 (wording) named by ID; the owner checks a Gujarati receipt on their phone.
- [ ] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [ ] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [ ] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 8
- Requirements: 37, 38, 39, 40
- Technical Decisions: 1, 7, 8
- Testing Strategy: 2, 3, 6
- Interview Ledger: L14, L21, L22, L41, L43

## Blocked by
- #324
- #327
