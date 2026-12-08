# Issue #333: Stage 2B: Refunds and cancellations

- **State:** open
- **Opened:** 2026-12-08 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/333

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
The refund policy amount, refund requests when a family cancels and a full-refund suggestion when the committee cancels, `issueRefund` for card refunds through Stripe and recorded refunds for other methods, dismissing a request, the refunds-due list when an event with payments is cancelled, and merging duplicates moving their money.

## Required context
- Spec #321 Requirements 31, 32, 33, 33c, 35, 36; Technical Decision 3; L15, L16, L26, L35, L36, L40, L43.
- `cancelRegistration` (family and committee), `mergeRegistrations` (`functions/src/registration/`), event deletion or cancellation paths; refunds come off the fee unless Finance targets the donation.

## Acceptance criteria
- [ ] TDD: the pure refund-policy calculation (dated percentages, keeping the card fee) with shared cases.
- [ ] When a family cancels with money paid, My registration shows the policy's refund and a `refundRequest` is stored and reaches Finance (Refund due list and alert); a committee cancellation suggests a full refund; donations are not refunded unless Finance chooses.
- [ ] `issueRefund` (money.refund) refunds full or part: card refunds through the gateway to the original card, other methods recorded with method and reference; each writes the ledger and change log, updates the balance and emails a numbered refund receipt; `dismissRefundRequest` records a reason.
- [ ] Cancelling an event with payments lists every group's refund due for Finance.
- [ ] Merging duplicates moves payments, refunds and donations to the kept registration with `transfer` entries, works its fee out again, shows Refund due on overpayment and logs what moved; nothing is charged or refunded automatically.
- [ ] Widget tests for the cancel screen's refund line and the Refund sheet; robot journey: Finance refunds a cancelled family; backend tests; acceptance tests C-06, C-10, C-13 named by ID.
- [ ] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [ ] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [ ] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 10, 12
- Requirements: 31, 32, 33, 33c, 35, 36
- Technical Decisions: 3
- Testing Strategy: 1, 2, 4, 5, 6
- Interview Ledger: L15, L16, L26, L35, L36, L40, L43

## Blocked by
- #330
- #332
