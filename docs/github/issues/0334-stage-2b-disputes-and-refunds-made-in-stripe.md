# Issue #334: Stage 2B: Disputes and refunds made in Stripe

- **State:** open
- **Opened:** 2026-12-08 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/334

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
Chargebacks, won and lost disputes, refunds made in the organizer's Stripe dashboard and failed refunds, all from Stripe events.

## Required context
- Spec #321 Requirements 33a, 33b, 34; Technical Decision 4; L16, L43.

## Acceptance criteria
- [ ] `charge.dispute.created` writes `disputeOpened`, marks the group Disputed, returns the amount to owing and alerts Finance at once by email and push; `charge.dispute.closed` writes `disputeWon` (restoring it) or `disputeLost`.
- [ ] A `charge.refunded` with no CrewPoint refund behind it is recorded as made in Stripe (`madeInStripe`), gets a refund receipt and alerts Finance.
- [ ] A failed refund (`charge.refund.updated` failed or `refund.failed`) writes `refundReversed`, shows Refund due again and alerts Finance.
- [ ] Repeated and out-of-order events record once; backend tests for each; acceptance test C-19 named by ID.
- [ ] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators (check the jest "Test Suites:" line); every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`; no test can reach Stripe (the gateway refuses under emulators and `demo-` projects).
- [ ] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- User Stories: 14
- Requirements: 33a, 33b, 34
- Technical Decisions: 4
- Testing Strategy: 2, 6
- Interview Ledger: L16, L43

## Blocked by
- #333
