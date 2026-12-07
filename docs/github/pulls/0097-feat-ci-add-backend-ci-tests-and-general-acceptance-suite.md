# Pull request #97: feat(ci): add backend CI tests and general acceptance suite

- **State:** merged
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-03
- **Merged:** 2026-11-03
- **Branch:** `feat/acceptance-suite-ci`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/97

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Implements #48, part of Stage 1 (#44).

- **Backend tests in CI:** `functions.yml` runs `npm test` under the emulators, and also triggers on `firestore.rules`, `storage.rules` and `firestore.indexes.json`.
- **Emulator-only project:** backend tests now run on `demo-crewpoint`, which can only reach emulators, and a new test enforces it.
- **General acceptance suite:** `test_convention/` and `functions/test_convention/` are now `test_acceptance/`. The convention fixture and its expected values are byte-identical. `jest.convention.config.js` is now `jest.acceptance.config.js`.
- **Fixtures:** adds party, wedding, cricket, golf and a minimal blank fixture, with a check that recalculates each one's expected numbers.
- **Finished-scenario gate:** `acceptance.yml` fails only if a scenario in `test_acceptance/finished_scenarios.json` goes red, has no passing test, or a test file cannot load. It starts with H-07 and N-00.

## Test plan
- [x] `flutter analyze` and `dart run custom_lint`: no issues
- [x] `flutter test`: 865 passed, 4 skipped
- [x] `npm run build` and `npm test`: 171 passed
- [x] Fixture checks: 60 passed. Gate tests: 14 passed
- [x] Gate passes on real results, with 23 planned-gap failures still red, and reports a red finished scenario
- [ ] `functions` and `acceptance` jobs pass on this PR

Closes #48

🤖 Generated with [Claude Code](https://claude.com/claude-code)
