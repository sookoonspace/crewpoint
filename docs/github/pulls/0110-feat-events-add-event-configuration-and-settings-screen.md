# Pull request #110: feat(events): add event configuration and settings screen

- **State:** merged
- **Opened:** 2026-11-04 by sookoonspace
- **Closed:** 2026-11-04
- **Merged:** 2026-11-04
- **Branch:** `feat/event-configuration`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/110

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Implements #59, the first item in slice 1.3.

## What changed
- **Event fields:** new events need only a title. Older events read with the same defaults, so no data migration is needed.
- **`templateId` replaces `EventType`:** the old names stay on older events as display text only. The type chips are gone from the create and edit screens.
- **Personal organizer:** created on a person's first event, in the same transaction. Only the server can write it, so nobody can verify themselves.
- **Settings screen:** `/dashboard/event/:eventId/settings`, for owners and admins. Covers time zone, venues, currency, languages, capacity against the current count, and member limit.
- **`changeEventCurrency`:** refuses once the event has any expense or charge. The control is also disabled in the UI.
- **Rules:** clients can't change `organizerId`, `templateId`, `eventType` or `memberCount`, and `capacity` and `memberLimit` must be positive whole numbers or empty.
- **Drift:** schema v9, with a migration test.

## Decisions to check
- **Verified rate:** the urgent limit reads `organizer.verified`, but both rates stay at 5 because the Spec gives no separate number. Verification has no effect until a rate is chosen.
- **Unknown time zones:** `createEvent` falls back to `UTC` instead of refusing, so an odd phone zone can't block creating an event.
- **Time zone field:** it's validated text for now. #63 brings the zone list and replaces it with a picker.
- **Capacity count:** it uses `memberIds.length` until participants exist in #75.

## Scenarios
None added to the finished list. A-01's tests now pass, but it also depends on venue details in #81. GE-07 finishes with #63.

## Testing
- `flutter analyze` and `custom_lint`: clean.
- `flutter test`: 982 passed, 4 skipped.
- `npm run build` and `npm test`: 398 passed.
- Backend acceptance: the 12 failures are all planned gaps, none on the finished list.
- Backend, migration and model tests were written first and seen failing, in batches per layer rather than strictly one behaviour at a time. The settings screen tests were written right after the screen.

## Deploy
Not deployed. `crewpoint-dev` needs `changeEventCurrency`, the updated `createEvent`, `deleteUserAccount` and `onUrgentMessageCreated`, and the new rules. Until then, changing currency fails on dev, and new events there get no organizer.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
