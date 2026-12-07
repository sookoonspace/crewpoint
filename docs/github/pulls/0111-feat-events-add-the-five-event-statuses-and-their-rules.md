# Pull request #111: feat(events): add the five event statuses and their rules

- **State:** merged
- **Opened:** 2026-11-04 by sookoonspace
- **Closed:** 2026-11-04
- **Merged:** 2026-11-04
- **Branch:** `feat/status-lifecycle`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/111

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Implements #60, and adds GE-08 to the finished list.

## What changed
- **Statuses:** `draft`, `published`, `live`, `ended` and `archived`, in `EventModel`, rules and callables.
- **New events start as `draft`:** the owner chose this, and it's recorded as L23 in the Spec. Creating an event now offers "Publish and invite", and a draft's event screen offers Publish in place of inviting.
- **Automatic changes:** `onEventStatusScheduled` runs every 15 minutes with a clock seam. Events without dates stay put.
- **Server enforcement:**
  - `joinEvent` and `generateInviteCode` work only when published or live.
  - Ended closes tasks to plain members and keeps chat and money open.
  - Archived refuses every write and callable except deleting the event, and a restore by an organizer.
- **UI:** a status control in settings, a status badge, and the task, expense and chat actions hidden when they'd be refused.
- **Mapping:** `active` reads as `ended` past the end date, or else `published`, on both client and server. #65 uses the same function for the data migration.

## Decisions to check
- **Plain members in drafts:** Firestore rules can't filter a list query by status, so the event list could show a draft to a plain member. Instead, plain members are kept out: no joining, no going back to draft once there are any, and no demoting an admin while in draft. Direct reads are also refused, and the app hides drafts.
- **Changes by hand win:** a start or end time only counts if it passed after the last hand change (`statusSetAt`). Without this, setting an event back to published after its start would flip it to live again within 15 minutes.
- **End dates:** the date pickers store midnight, so an end at midnight in the event's zone runs to the end of that day. Otherwise events would end a day early.
- **Joining after an event ends:** the Spec doesn't name this directly. I treated it as "everything else is read-only", so it's refused.

## Known limit
Task tiles and edit screens are not hidden for read-only states. The server refuses those writes and the existing error shows. Only creating tasks is hidden.

## Testing
- `flutter analyze` and `custom_lint`: clean.
- `flutter test`: 1,008 passed, 4 skipped.
- `npm run build` and `npm test`: 461 passed.
- Backend acceptance: all GE-08 tests pass, and the only failures are the same 12 planned gaps.
- Backend and model tests were written first and seen failing, in batches rather than strictly one behaviour at a time. UI tests were written after the screens.

## Deploy
Not deployed. `crewpoint-dev` still runs slice 1.2, so #59 and #60 need deploying together, functions before rules. Older app builds will not understand the new statuses. Until then, a build from `main` won't have `changeEventCurrency` on dev, and events it creates start as `active`, not `draft`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
