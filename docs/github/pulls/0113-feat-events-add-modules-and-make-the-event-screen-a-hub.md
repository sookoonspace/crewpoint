# Pull request #113: feat(events): add modules and make the event screen a hub

- **State:** merged
- **Opened:** 2026-11-05 by sookoonspace
- **Closed:** 2026-11-05
- **Merged:** 2026-11-05
- **Branch:** `feat/modules-and-hub`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/113

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Implements #62, and adds GE-02 to the finished list.

## What changed
- **Settings:** switches for chat, budget and tasks under "What this event uses". A module missing from the map counts as on, so older events keep working.
- **Event screen:** one entry per enabled module, as a list on phones and a grid from 840 px, with a message when everything is off.
- **Routes:** `ModuleGuard` covers the chat, budget, tasks and task detail routes, so a saved link or notification explains the module is off and returns to the event.
- **Global tabs:** the Tasks, Chat and Budget tabs leave out that event's data for a turned-off module.
- **Server:** rules refuse messages, task and checklist changes, and expense deletion. `saveExpense`, `recordSettlement`, `disputeSettlement` and `markTaskComplete` refuse too. Reading stays allowed and no data is removed.
- **Reminders:** `onTaskDueScheduled` skips a task whose event has tasks off, and leaves it unflagged so it can still remind if they come back on in time.

## Decisions to check
- **Debts disappear from the global Budget tab while budget is off:** that's what Req 22 asks for, but it means someone owed money won't see it there until budget is back on.
- **Morning digest:** `onDigestSummary` still counts tasks and debts from turned-off modules, because it uses collection-wide counts that can't filter by event. It's a summary, not a write, so I've left it. Tell me if it should change.
- **Agenda:** it arrives with #82, so it isn't on the hub yet.

## Testing
- `flutter analyze` and `custom_lint`: clean.
- `flutter test`: 1,028 passed, 4 skipped.
- `npm run build` and `npm test`: 481 passed.
- Backend acceptance: GE-02 passes, and the only failures are the same 12 planned gaps.
- Rules and callable tests were written first and seen failing. App tests were written alongside the code.

## Deploy
Not deployed. #59, #60, #61 and #62 need deploying together, functions before rules.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
