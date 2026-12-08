# Issue #338: Stage 2B: Deleted accounts and money record keeping

- **State:** open
- **Opened:** 2026-12-08 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/338

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
Account deletion keeps money records for 7 years with the person shown as "Deleted user", rebuilds their receipt PDFs without emailing them, and clears sender names on payment reports.

## Required context
- Spec #321 Requirement 51; Technical Decision 11; L30, L44.
- `deleteUserAccount` and `functions/src/participants/accountData.ts`.

## Acceptance criteria
- [ ] Deleting an account keeps ledger entries, receipts and payment reports; names on them become "Deleted user"; receipt numbers, dates, amounts and methods stay.
- [ ] The person's receipt PDFs are rebuilt with the same receipt number, date and amounts and only the name replaced by "Deleted user", and no email is sent.
- [ ] Sender names on their payment reports are cleared; the 7-year retention is a named constant.
- [ ] The privacy policy line for the lawyer is added to the to-do list.
- [ ] Backend tests for each; acceptance test Z-06 (retention) named by ID.
- [ ] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- Requirements: 51
- Technical Decisions: 11
- Testing Strategy: 2, 6
- Interview Ledger: L30, L44

## Blocked by
- #332
