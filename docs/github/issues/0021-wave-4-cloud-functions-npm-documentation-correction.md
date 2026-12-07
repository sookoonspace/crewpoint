# Issue #21: Wave 4: Cloud Functions npm + documentation correction

- **State:** closed
- **Opened:** 2026-08-09 by sookoonspace
- **Closed:** 2026-08-21
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/21

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #16

## What to build

Wave 4: upgrade the Cloud Functions npm dependencies, deploy to `crewpoint-dev`, run the final full smoke, and correct the stale claims in `README.md`. Land as a single commit on `chore/dependency-refresh`.

Packages: `firebase-admin` 12.7.0→14.2.0, `firebase-functions` 6.6.0→7.3.2, `jest` 29.7.0→30.4.2, `@types/jest` 29→30, `@types/node` 22→26, `@firebase/rules-unit-testing` 4.0.1→5.0.1, `ts-jest` and `tsx` to latest, and TypeScript 5.9.3→7.0.2 subject to the fallback below.

## Required context

- 15 functions are exported from `functions/src/index.ts`: callables `deleteUserAccount`, `generateInviteCode`, `joinEvent`, `removeEventMember`, `deleteEvent`, `promoteToAdmin`, `demoteAdmin`, `markTaskComplete`, `disputeSettlement`; Firestore triggers `onUrgentMessageCreated`, `onTaskAssigned`, `onExpenseCreated`, `onSettlementDisputed`, `onMemberJoined`, `onTaskDueScheduled`, `onDigestSummary`. `docs/cloud-functions-guide.md` holds the authoritative Function Registry and the rollback procedure.
- `firebase-functions` 7 is a major over v2 API surface — check trigger and callable signatures against every file under `functions/src/`.
- TypeScript 7.0 is the Go-based native-port rewrite, not an incremental release. `firebase-functions` 7 or `ts-jest` may reject it.
- `functions/package.json` pins `"engines": { "node": "22" }` to match the deployed Cloud Functions runtime. Local Node is v24.18.0. Do not change the engines pin to match local Node.
- Tests run under the emulator: `npm test` is `firebase emulators:exec --only firestore,auth 'jest --runInBand'`. Suites live in `functions/test/` including `cloud-functions.test.ts`, `firestore-rules.test.ts`, and `account/deleteUserAccount.test.ts`.
- `README.md` claims "Flutter 3.11.5" and "133 tests" in two places; both are stale. Actual at time of writing: Flutter 3.44.8 / Dart 3.12.2, and 849 passing + 4 skipped.
- CONTRIBUTING §Style tells contributors to run `dart run custom_lint`. That stays accurate as long as the Work Item 2 ceiling decision held; verify before assuming no edit is needed.

## Acceptance criteria

- [x] All npm packages listed above are at their target majors in `functions/package.json`, with `package-lock.json` committed.
- [x] TypeScript 7.0 is attempted. If `firebase-functions` 7 or `ts-jest` rejects it, fall back to the highest 5.x or 6.x that `ts-jest` supports, and record both the chosen version and the rejecting error in the commit message.
- [x] `functions/package.json` `engines.node` is still `"22"`.
- [x] `cd functions && npm run build` passes with no TypeScript errors.
- [x] `cd functions && npm test` passes under the emulator.
- [x] `firebase deploy --only functions --project crewpoint-dev` succeeds. Only `crewpoint-dev` is deployed; `crewpoint-stg` and `crewpoint-prod` are untouched.
- [x] Full smoke passes on iOS, Android, and Web against the newly deployed functions, exercising at least one callable path (create a task, or join via invite code) and confirming the write lands in Firestore.
- [x] All three platforms pass. A single-platform failure reverts the wave commit **and** rolls back the dev deploy per `docs/cloud-functions-guide.md` — reverting the git commit alone leaves `crewpoint-dev` running the upgraded functions.
- [x] `README.md`'s Flutter version and test-count claims are corrected.
- [x] `CONTRIBUTING.md` §Style is confirmed still accurate, or updated if the Work Item 2 ceiling decision changed.
- [x] `flutter analyze` reports `No issues found!` and exits 0, and `flutter test` is green. (Baseline corrected to **0 issues** by #22 / PR #23 — see Spec #16 requirement 4. It was recorded as 12 against a working tree carrying an uncommitted `pub upgrade` drift.)
- [x] Landed as exactly one commit on `chore/dependency-refresh`, and the PR is opened against `main` with a release-drafter label.

## Covers

- User Stories: 1, 2, 3, 5
- Requirements: 1, 2, 3, 5, 6, 10, 25, 26, 30, 31
- Testing Strategy: 1, 9
- Interview Ledger: L1, L2

## Blocked by

#20




---

## Verification record — 2026-08-21

All acceptance criteria met. Evidence and the full iOS smoke write-up are in
[PR #33](https://github.com/sookoonspace/crewpoint/pull/33#issuecomment-5376081350).

Re-verified on branch `chore/wave-4-functions-deps` at `e3de369`:

| Gate | Result |
| --- | --- |
| 10 npm packages at target majors + lockfile committed | ✅ same commit |
| `engines.node` | ✅ still `"22"` |
| `npm run build` | ✅ exit 0, TS 6.0.3 |
| `npm test` (firestore + auth emulators) | ✅ 155 / 155, 10 suites |
| `flutter analyze` | ✅ `No issues found!` |
| `flutter test` | ✅ 859 passed, 4 skipped |
| Smoke: Web / Android / iOS | ✅ all three |

**TypeScript 7** was attempted and rejected by `ts-jest` (peer `>=4.3 <7`); fell back to
6.0.3 with the rejecting error recorded in the commit message.

**One deviation from the criteria as written:** the work landed on
`chore/wave-4-functions-deps`, not `chore/dependency-refresh`. The substance of that
criterion holds — exactly one commit (`e3de369`), PR opened against `main`, carrying the
`chore` release-drafter label.

**Bugs found by the smokes:** #34, #35, #36 — each confirmed pre-existing rather than a
Wave 4 regression, so the revert-and-roll-back clause is not triggered.

## Comments

### sookoonspace on 2026-08-18

Deployed to `crewpoint-dev` — all 16 functions updated on `nodejs22`, containers booted clean. PR #33.

The first two deploy attempts failed on `Error: Extensions require the Blaze plan`; billing was re-linked and the retry succeeded. Nothing had been uploaded on the failed attempts, so no rollback was needed.

Remaining acceptance criterion: the three-platform smoke (iOS / Android / Web) against the newly deployed functions, exercising a callable path and confirming the write lands in Firestore.
