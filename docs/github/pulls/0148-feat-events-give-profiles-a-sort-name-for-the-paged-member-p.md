# Pull request #148: feat(events): give profiles a sort name for the paged member picker

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/80-member-picker-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/148

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #80 (Req 43a). Server half; the app PR follows.

- `events/{id}/profiles/{uid}` now carries `sortName` (lower-case name, trimmed; no name sorts last as ``) and `inEvent` (true while the person is in the event, false after they leave).
- New composite index `profiles (inEvent, sortName)`, so the app can page and prefix-search the people in an event instead of loading every profile.
- `migrateToMembers.ts` fills both fields on existing profiles (rerun before the app reaches dev).
- Rules are unchanged; a rules test covers the picker query for members and outsiders.

Tests: functions 1,054 pass.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
