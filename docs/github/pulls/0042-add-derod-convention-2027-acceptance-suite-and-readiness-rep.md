# Pull request #42: Add Derod Convention 2027 acceptance suite and readiness report

- **State:** merged
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-03
- **Merged:** 2026-11-03
- **Branch:** `test/derod-convention-v2`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/42

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Adds the Derod Gaam Convention 2027 acceptance spec, its test suite and the readiness report. Start with `docs/testing/CONVENTION_TEST_REPORT_v3.md`.

**The report's finding: CrewPoint is not ready for this event yet.** Most event-specific features are not built, or come from the registration tool being bought.

## Changes
- `docs/testing/`: the owner's v2 spec, the updated v3 spec and the generated report.
- `test_convention/` and `functions/test_convention/`: 157 scenarios tracked by ID, with real tests where the app has something to exercise and skipped entries with reasons elsewhere.
- `test_convention/generate_report.py`: builds the report from real results, and refuses a status they contradict.
- `functions/jest.convention.config.js`: separate Jest config for this suite.

No app code changes.

## Failing tests are intentional
These tests live outside `test/` and `functions/test/`, so CI's default runs do not include them. **21 pass and 23 fail in the latest results, and each failure is a known product gap in the report.** They should turn green as the gaps get built.

The backend tests were re-run after #39 and #40 merged. The Flutter capability tests were last run before those merges, which changed no code they cover. Nothing in this suite writes to a real project.

## Test plan
- [x] `flutter analyze`: no issues
- [x] Spec checks: 18 pass, 132 scenarios registered as skipped
- [x] Default `flutter test`: unaffected, since the suite sits outside `test/`
- [x] Convention suites run under the emulator

🤖 Generated with [Claude Code](https://claude.com/claude-code)
