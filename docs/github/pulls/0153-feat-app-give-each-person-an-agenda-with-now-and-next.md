# Pull request #153: feat(app): give each person an agenda with now and next

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/agenda-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/153

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

App half of #82 (Stage 1.7: Attendance policies and personal agenda). Server half: #152.

**Attendance (Req 50)**
- Settings: "Who attends sessions" (from arrival to departure, invited only, everyone, sign-up).
- Session form: "Who attends" can follow the event or override it, so K1 can be sign-up in an arrival-to-departure event.
- Participant screen: arrival and departure (in the event's zone), and a switch per session. Each switch stores the smallest exception (`setAttending`): removes an opt-out, sign-up or invitation where that is enough, else adds one. Only `participants.edit` invites; a group's adult sees "Only organizers can invite."
- Group sheet: organizers invite a whole group to sessions.
- `attends()` in Dart runs the same 20 cases as the server's copy (`functions/test/fixtures/attendance_cases.json`).

**Agenda (Req 51, `agenda`, hub entry)**
- The viewer's group: each session shows who goes, with a filter by person. Now and next at the top (`clockProvider`, refreshed each minute; a session with no end lasts an hour). Someone with no attendee record sees the whole schedule, with a note.
- Loading, empty, error with retry.

**Offline (Req 74)**
- The viewer's own participant record, their groups' people and groups are mirrored in Drift (`my_records`).
- Sessions, tasks, chat and the agenda record their last server snapshot (`mirror_syncs`, via `includeMetadataChanges`), and show "Offline. Last updated …" while reading from the cache.
- Drift v15, with migration test.

Decisions recorded in the spec (Req 50): session override, who may set what, agenda by group with a person filter.

J-05 and J-06 are finished and on the CI list.

Tests: attendance (shared fixture + toggles), agenda and now-and-next, repositories, migration, sync DAO, offline note, settings, hub, 11 agenda journeys, layout at 200% text, acceptance.

Closes #82

🤖 Generated with [Claude Code](https://claude.com/claude-code)
