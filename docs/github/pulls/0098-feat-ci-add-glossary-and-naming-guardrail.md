# Pull request #98: feat(ci): add glossary and naming guardrail

- **State:** merged
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-03
- **Merged:** 2026-11-03
- **Branch:** `feat/naming-guardrail`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/98

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Implements #46, part of Stage 1 (#44).

- Adds `GLOSSARY.md`, with a one-line definition of each term and examples per event type.
- Adds a guardrail that fails CI when `family`, `meal`, `derod`, `wedding`, `cricket`, `golf` or `tee` appear as whole words in identifiers or user-facing strings in `lib/` or `functions/src/`. Comments, Riverpod's `.family` and `fontFamily` are exempt, and any other exception must be listed in `listedExceptions`.
- Runs the guardrail in `flutter.yml`, and adds GE-05 to the finished-scenario list.

## Test plan
- [x] `flutter analyze` and `dart run custom_lint`: no issues
- [x] `flutter test`: 865 passed, 4 skipped
- [x] Guardrail tests: 23 passed, including one proving every real file is read to its last line
- [x] Banned words added to a real Dart and TypeScript file were flagged, then reverted
- [ ] `flutter` and `acceptance` jobs pass on this PR

Closes #46

🤖 Generated with [Claude Code](https://claude.com/claude-code)
