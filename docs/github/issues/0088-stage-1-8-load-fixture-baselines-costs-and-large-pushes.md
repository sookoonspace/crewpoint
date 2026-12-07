# Issue #88: Stage 1.8: Load fixture, baselines, costs and large pushes

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-12
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/88

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Generate deterministic load fixtures, record baselines and costs per tier, and make large push sends read recipients in batches.

## Required context
- `functions/src/notifications/sendPush.ts` and `functions/src/utils/batch.ts`.
- Local timings are baselines rather than production promises.
- Open Question 6: revisit the baselines after measurement.

## Acceptance criteria
- [x] A deterministic load fixture generates 108 groups and 400 people, and a 2,000-person tier.
- [x] Baselines are recorded: import of 400 under 2 minutes, a roster page under 1 second, counts under 2 seconds at 2,000.
- [x] A measured cost estimate per tier covers reads, writes and function runs.
- [x] Large push sends read recipients in batches, not one read per person, and fit the function's time limit at 2,000 recipients, measured with a mocked transport.
- [x] If this cannot hold at 5,000, the limit is recorded for Stage 3's message queue.
- [x] Timings are recorded in the report, on emulators only.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenarios S-02, S-08, GE-09 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- Requirements: 60, 61, 61a, 83
- Testing Strategy: 5
- Scenarios: S-02, S-08, GE-09
- Interview Ledger: L7, L11

## Blocked by
- #77 Stage 1.6: Roster import
- #83 Stage 1.7: Server-calculated counts
- #85 Stage 1.8: Chat paging and mirror fixes
- #87 Stage 1.8: Expense and task mirrors apply only changes
