# Issue #331: Stage 2B: Donations

- **State:** closed
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-11
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/331

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
The optional Donation step, the processing-fee help box, Review's fee, donation and total, changing or adding a donation through `setDonation`, "Donation not yet sent", and donations kept apart from fees everywhere.

## Required context
- Spec #321 Requirements 27, 28, 29, 29a, 29b, 30, 48; L4, L13, L14, L40, L43.
- The form's steps (`FormStep`, `RegistrationFormSpec`); drafts keep the donation choice.
- Finance's split on Zelle and check confirmations is in #328.

## Acceptance criteria
- [x] With the donation box on, a Donation step before Review shows the organizer's heading and note (English and Gujarati), suggested amounts, "Other amount" and "No, thank you", with nothing pre-selected; the choice is kept in drafts and sent as `donation.pledged`.
- [x] With processing help on, Review shows a never pre-ticked "Add $X to help cover processing fees" box, recorded as a donation line ("Help with processing fees"); no fee ever depends on the payment method.
- [x] Review shows "Fee $300 · Donation $51 · Total $351"; one payment covers both, fee first.
- [x] `setDonation` (contact or linked adult) changes or removes an unpaid donation or adds more later from My registration, expiring any open payment page; My registration shows "Donation not yet sent: $N" with Pay when the fee is paid.
- [x] Donation amounts are visible only with money.read and to the family itself.
- [x] Widget tests for the Donation step, processing box and Review; robot journey: a family registers with a donation and pays by card; backend tests for `setDonation` and allocation.
- [x] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 7
- Requirements: 27, 28, 29, 29a, 29b, 30, 48
- Testing Strategy: 2, 4, 5
- Interview Ledger: L4, L13, L14, L40, L43

## Blocked by
- #327
- #330
