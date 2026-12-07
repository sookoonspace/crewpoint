# Pull request #151: feat(app): build a multi-day schedule of sessions across venues

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/schedule-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/151

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

App half of #81 (Stage 1.7: Sessions and venues). Server half: #150.

**Schedule (`schedule`)**: by day (in the event's time zone) or by venue. By venue lists every venue, including ones with no sessions such as parking, with the address or "Address to be announced", directions and an Open map button (the organizer's link, or a search for the address), then sessions with no venue. Loading, empty, error with retry. Hidden drafts are marked for editors and absent for everyone else.

**Session (`schedule/:sessionId`, `new`)**: details for readers (time and zone note, placeholder, type, tags, capacity, who it is for, venue card or "Location to be announced"). Editors with `schedule.edit` get a form: title, day, start, optional end (past midnight ends the next day), time to be confirmed, venue or location to be announced, type with suggestions from types already used, tags, capacity, eligibility (age bands and standard field answers), hidden. A failed save keeps the form with a retry; offline saves report as pending; leaving with changes asks first.

**Venues**: settings gain map link (http/https only) and directions; an empty address is "to be announced".

**Module**: `schedule` joins the module switches and the event hub.

**Data**: `SessionRepository` mirrors `sessions` into Drift (schema v14, migration test), replacing an event's rows in one transaction, with the `kIsWeb` fork and `ref.onDispose` teardown. Others than editors query `hidden == false`.

Decisions recorded in the spec (Req 48): eligibility is age bands plus field answers; a session can be hidden while drafted.

Scenarios A-01, A-02, A-05 and GAP-WED-12 are finished and added to `finished_scenarios.json`.

Tests: domain, repository, migration, settings, hub, 9 journeys, 200%-text layout, acceptance. `flutter analyze`, `custom_lint` clean; `flutter test` 1,410 pass; acceptance shows the same 6 known gaps.

Closes #81

🤖 Generated with [Claude Code](https://claude.com/claude-code)
