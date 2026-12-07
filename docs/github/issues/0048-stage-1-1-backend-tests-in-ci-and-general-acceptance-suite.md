# Issue #48: Stage 1.1: Backend tests in CI and general acceptance suite

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-03
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/48

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Run functions tests under the emulators in CI, rename the convention suite to a general acceptance suite with one fixture per template, and add a gate on finished scenarios.

## Required context
- `.github/workflows/functions.yml` runs only `npm run build` today, and does not trigger on rules or index changes.
- `test_convention/`, `functions/test_convention/`, `functions/jest.convention.config.js`, `test_convention/generate_report.py`, `scripts/check_platform_plan.py`.

## Acceptance criteria
- [x] `npm test` for functions runs under the emulators in CI.
- [x] The job also triggers on `firestore.rules`, `storage.rules` and `firestore.indexes.json`, as well as `functions/**`.
- [x] `test_convention/` and `functions/test_convention/` are renamed to `test_acceptance/`, with `generate_report.py` and `jest.convention.config.js` updated.
- [x] The suite has one fixture per template: the convention fixture and its expected values stay as they are, and party, wedding, cricket and golf fixtures are added.
- [x] CI runs a list of finished scenario IDs from the acceptance suite, and fails if any of them goes red. Unfinished scenarios stay outside this list, so a planned gap does not block work.
- [x] Automated tests use emulators only, and none writes to a real project.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- Requirements: 4, 5, 5a
- Testing Strategy: 2 (Acceptance), 4
- Interview Ledger: L12

## Blocked by
None - ready to start
