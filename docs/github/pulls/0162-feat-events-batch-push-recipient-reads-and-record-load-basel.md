# Pull request #162: feat(events): batch push recipient reads and record load baselines

- **State:** merged
- **Opened:** 2026-11-12 by sookoonspace
- **Closed:** 2026-11-12
- **Merged:** 2026-11-12
- **Branch:** `feat/load-baselines`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/162

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

#88 (Stage 1.8: Load fixture, baselines, costs and large pushes). Req 60, 61, 61a, 83.

- **Large pushes (Req 61a):** `sendCategorizedPush` read two documents per recipient one at a time. It now reads preferences and event mutes 300 at a time with `getAll`. With a mocked transport on the emulator: 2,000 recipients **9.6 s → 0.26 s** (3,800 single reads → 14 batched); 5,000 **21.7 s → 0.41 s**. Both fit the 30-second trigger limit, so 5,000 holds and no reading limit is recorded for Stage 3; real FCM delivery time is left for Stage 3 to measure.
- **Load fixture (Req 60):** `functions/test_acceptance/loadFixture.ts` generates 108 groups / 400 people (same sizes as the app's `scaleFamilies()`) and 539 groups / 2,000 people, deterministically.
- **Baselines (`load.test.ts`, emulator):** import 0.53 s / 1.42 s; roster page 18 / 17 ms; counts 48 / 137 ms at 400 / 2,000. Targets: import < 2 min at 400, page < 1 s, counts < 2 s at 2,000.
- **Cost (Req 61, S-08):** reads and writes per operation are counted during the run; `docs/testing/load-baselines.md` records them and a monthly estimate per tier from stated assumptions and current list prices: about $0 at 400, $1.60–$3.20 at 2,000, $4.60–$9.20 projected at 5,000 (reads dominate; email and SMS are Stage 3).
- The Dart S-02 test, which checked for a missing import path, now checks the fixture and the app's import path.

S-02, S-08 and GE-09 are finished and on the CI list. Open Question 6 stays open until a real device and project are measured.

`npm run build`, `npm test` (1,125) pass. Server acceptance shows the same 8 known gaps as `main` (notifications, S-01, S-03); Flutter acceptance is down to 4 known gaps.

Closes #88

🤖 Generated with [Claude Code](https://claude.com/claude-code)
