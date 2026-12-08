# Issue #339: Stage 2B: Readiness for taking payments

- **State:** open
- **Opened:** 2026-12-08 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/339

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
Close out 2B-1: the end-to-end card acceptance test, the scenario records and v4 report, the manual Stripe test-mode and device checklist in the release checklist, CLAUDE.md and the platform plan, and the owner's live-readiness items.

## Required context
- Spec #321 Requirements 52, 53; Testing Strategy 6, 7; Follow-Ups; L24, L38.
- `test_acceptance/fixtures/scenarios.json`, `finished_scenarios.json`, `generate_report.py`, `docs/release/registration-release-checklist.md` (or a money checklist beside it), `ai_specs/event-platform-plan.md`.

## Acceptance criteria
- [ ] Acceptance tests C-02 (card payment, paid and receipt) and C-05 (pay at check-in recorded by Finance; the volunteer desk stays Stage 5) named by ID; every finished C scenario, Z-06 and GAP-WED-15 is in `finished_scenarios.json`, `scenarios.json` updated and the v4 report regenerated.
- [ ] A money release checklist: on dev in Stripe test mode with Stripe's CLI forwarding events, card in iPhone Safari and in the iPhone app, Apple Pay, Google Pay on Android, a declined card, a refund, a Gujarati receipt PDF on a phone; each ticked with a date.
- [ ] The owner's items are on the to-do list with instructions: Sookoon's Stripe platform account and Connect, the nonprofit connecting on prod by Jan 15, 2027, the convention's money settings, the $1 live payment and refund before registration opens, and the privacy policy line.
- [ ] `ai_specs/event-platform-plan.md` Stage 2B updated (PDF receipts and reports in 2B-1, X-04 to 2B-2); CLAUDE.md Architecture covers the money feature.
- [ ] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail and cspell pass.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section, "What CrewPoint Can Do" (Claude Doc and `docs/what-crewpoint-can-do.md`) and the to-do list are updated for what landed.

## Covers
- Requirements: 52, 53
- Testing Strategy: 6, 7
- Interview Ledger: L24, L38, L42

## Blocked by
- #328
- #331
- #334
- #335
- #336
- #337
- #338
