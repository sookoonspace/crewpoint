# Pull request #106: fix(budget): neutralise formula cells in CSV exports

- **State:** merged
- **Opened:** 2026-11-04 by sookoonspace
- **Closed:** 2026-11-04
- **Merged:** 2026-11-04
- **Branch:** `fix/csv-formula-neutralising`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/106

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Implements #55, part of Stage 1 (#44). Finishes FND-07.

Cells starting with `=`, `+`, `-`, `@`, tab or carriage return now get a leading apostrophe, so a spreadsheet treats them as text rather than running them. The expense CSV is the only CSV export today, and #84 can use the same helper, `neutraliseCsvCell`.

## Decision worth a look
**All cells, including numbers:** the Spec says every cell, so a stored negative amount would also be neutralised. New amounts cannot be negative since #49, so this only affects old records.

## Test plan
- [x] `flutter analyze` and `dart run custom_lint`: no issues
- [x] `flutter test`: all passing, with unit tests for each leading character
- [x] Gate: FND-07 is green

Closes #55

🤖 Generated with [Claude Code](https://claude.com/claude-code)
