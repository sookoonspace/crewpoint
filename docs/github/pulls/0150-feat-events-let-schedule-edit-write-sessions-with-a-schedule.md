# Pull request #150: feat(events): let schedule.edit write sessions, with a schedule module

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/sessions-rules`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/150

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Server half of #81 (Stage 1.7: Sessions and venues).

- `events/{eventId}/sessions/{sessionId}` rules: every member reads sessions that are not hidden; a hidden session is a draft only `schedule.edit` sees, so others list with `hidden == false`. Writes need `schedule.edit`, a well-formed document (title, start, optional end not before start, placeholder and TBA flags, type, up to 20 tags, capacity, eligibility of category IDs and filter tags, `updatedBy`/`updatedAt`), the `schedule` module, and the task status rules (ended: `event.manage` only; archived: nobody).
- `createEvent` starts new events with `schedule: true` in `modules`.
- `deleteEvent` already deletes recursively, so sessions go with the event.

Tests: `functions/test/sessions.test.ts` (8 rules tests), `createEvent` default modules. `npm run build` and `npm test` pass (1,062 tests).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
