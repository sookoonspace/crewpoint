# Pull request #114: feat(events): show dates in the event's time zone

- **State:** merged
- **Opened:** 2026-11-05 by sookoonspace
- **Closed:** 2026-11-05
- **Merged:** 2026-11-05
- **Branch:** `feat/event-time-zones`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/114

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Implements #63, finishing slice 1.3, and adds GE-07 to the finished list.

## What changed
- **`timezone` package:** added at `^0.11.2`. The zone data is built into the code on all platforms, including web, which adds a few hundred KB to the web build.
- **Date-only events:** `startDate` and `endDate` are stored as midnight UTC with `dateOnly: true`, and read through `displayStart` and `displayEnd`, so they stay on the chosen date everywhere. Drift goes to v10.
- **Other dates:** task due and completed dates and recent expense dates show in the event's zone, including task PDFs. A chosen due date means that day where the event is.
- **Zone note:** the event header names the zone where the viewer's device reads a different time.
- **Picker:** settings now has a searchable zone list instead of the text field.
- **Automatic status changes:** date-only events go live at the start of their first day and end after their last day, in the event's zone, including across daylight saving.
- **Helpers for #81:** `eventLocalToUtc` and `inEventZone`, tested across a daylight-saving change.

## Bug fixed along the way
The global Budget tab and the profile added amounts in different currencies together, so €50 and $50 showed as $100 with a warning. Each currency now has its own card, and the profile lists them separately. GE-07 needs this.

## Known limits
- **Older events and tasks:** events with no `dateOnly` keep showing as before, on the device's clock. Older task due dates are midnight on the creator's device, so they can show a day off in a zone west of it. #65's migration handles this, and I've added a note there.
- **Overdue badge and My Tasks:** these still compare using the device's day, so the badge can flip a few hours early or late for someone far from the event.
- **Chat and expense times:** chat timestamps and the relative "2h ago" labels stay on the viewer's clock, since they're about when something happened to that person. The expense CSV keeps its machine-readable UTC timestamp.

## Testing
- `flutter analyze` and `custom_lint`: clean.
- `flutter test`: 1,042 passed, 4 skipped.
- `npm run build` and `npm test`: 486 passed.
- Backend acceptance: GE-07 passes, and the only failures are the same 12 planned gaps.
- Time, status and migration tests were written first and seen failing. The rest were written alongside the code.

## Deploy
**Not deployed, and this one matters.** The deployed `createEvent` ignores `dateOnly`, so a build from `main` against today's `crewpoint-dev` stores the new date format without the flag, and dates can show a day early west of UTC. Deploy #59 to #63 together, functions before rules, before testing date behaviour on a phone.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
