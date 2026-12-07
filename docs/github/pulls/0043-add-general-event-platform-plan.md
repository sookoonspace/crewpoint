# Pull request #43: Add general event platform plan

- **State:** merged
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-03
- **Merged:** 2026-11-03
- **Branch:** `docs/event-platform-plan`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/43

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Adds the plan for making CrewPoint a general event platform: conventions, sports, weddings and parties, of any size. The Derod Gaam Convention is one event on it and its first large real-world test.

Stages finish when their tests pass, not on a date. Stage 1 targets the end of November.

## Changes
- `ai_specs/event-platform-plan.md`: principles, shared vocabulary, modules, data model, permissions, eight stages with exit criteria, new scenarios and decisions.
- `scripts/check_platform_plan.py`: fails if any requirement is missing from the plan or sits in two stages.

Records the owner's decisions: build registration into the platform, design for 5,000 people and test at 2,000, let anyone create events, and migrate to a `members` subcollection now.

## Test plan
- [x] `python3 scripts/check_platform_plan.py`: 241 requirements, all planned, none duplicated

🤖 Generated with [Claude Code](https://claude.com/claude-code)
