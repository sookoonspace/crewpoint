# Pull request #222: feat(dashboard): rebuild Home and Event home in the new look (#199)

- **State:** merged
- **Opened:** 2026-11-19 by sookoonspace
- **Closed:** 2026-11-19
- **Merged:** 2026-11-19
- **Branch:** `feat/home-redesign`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/222

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #199 (Spec #186).

## What changed
- **Home**:
  - A greeting and a segmented Upcoming/Past filter.
  - Events grouped into Happening now, Upcoming and Drafts.
  - Each event card shows its cover thumbnail, dates, people, and a Live or Draft tag or a task progress ring.
- **Event home**, top to bottom:
  - The cover banner.
  - Status, title, dates and place.
  - Summary cards: people, tasks, and budget. Budget shows only to people who read every expense (Req 38c).
  - Up next (the next three sessions) and Open tasks (the three due soonest, with Overdue or Due chips).
  - The module tiles, Manage (edit, publish, invite), and the settings, archive, leave and delete actions.
- **From 840 px:** the page is capped at 960 px, the summary cards and module tiles go three to a row, and Up next and Open tasks sit side by side.
- **Design system:** everything uses Cp components, tokens and `context.strings` (the new `EventHomeStrings`). `event_tile.dart`, `dashboard_screen.dart` and `event_dashboard_screen.dart` leave the guard list.
- **`CpSectionHeader`:** the link now takes at most half the row, so it wraps at 200% text on a 320 px phone instead of overflowing. Normal sizes are unchanged.

## Tests
- Existing keys are kept. New keys:
  - `events.dashboard.stat.*`, `upNext`, `openTasks` and their links
  - `events.dashboard.session.{id}`, `events.dashboard.task.{id}`
  - `events.dashboard.archive`, `event.action.delete`
- `test/harness/event_home_overrides.dart` fakes the new task, session and expense reads for screen tests.
- The layout test now checks the 840 px grid instead of the old full-width dark header.
- `flutter analyze`, `custom_lint`, `flutter test` (1,739 passed) and the naming guardrail all pass.
- I checked light and dark at 390 and 1,280 px, and 200% text at 320, 390 and 1,280 px, using throwaway renders that are not committed.

No deploy is needed.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
