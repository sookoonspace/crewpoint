# Issue #65: Stage 1.4: Permissions, presets, member documents and migration script

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-06
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/65

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Add the permission catalogue, role presets, server-calculated member documents and the migration script. Existing reads stay on the arrays until #66.

## Required context
- Approved with the Work Item proposal (2026-11-03): migration maps creator to Owner, admins to Admin, and everyone else to Participant. Adding your own expense and creating tasks stay open to every member except Observer and Vendor, because no catalogue permission covers them and Req 34 preserves access.
- `firestore.rules`, `functions/src/events/` and `docs/cloud-functions-guide.md`.
- Member documents also hold group IDs for own-group checks (Req 26b), filled in by #75 and #78, and `expenses.readAll` per Technical Decision 4a, set from the access setting by #72.
- Automated tests use emulators and a seeded old-shape fixture. Running the script on a real project is a deliberate manual step in #66.
- Since #60, the status mapping is `mapLegacyStatus` in `functions/src/events/eventStatus.ts`. Use it in the migration script. Until then `active` keeps working everywhere it is read. Member documents must keep plain members out of drafts (L23), because list queries cannot filter them out in rules.
- Since #63, older events have no `dateOnly` and may have no `timeZone`. The migration should set `timeZone` from the creator's stored zone when known, and convert `startDate` and `endDate` to midnight UTC on the date they show on that zone, with `dateOnly: true`. Task due dates on older events are midnight on the creator's device, so check they read correctly in the event's zone.

## Acceptance criteria
- [x] `events/{id}/members/{uid}` holds `uid`, `roleIds`, `crewIds`, `permissions`, `participantId` and `joinedAt`.
- [x] The catalogue is exactly: `event.manage`, `event.transfer`, `members.manage`, `roles.manage`, `schedule.edit`, `updates.send`, `participants.read`, `participants.edit`, `participants.readPrivate`, `participants.import`, `group.readOwn`, `group.editOwn`, `registrations.manage`, `money.read`, `money.record`, `money.refund`, `money.dueAtDoor`, `budget.read`, `budget.edit`, `expenses.readAll`, `contributions.manage`, `tasks.manage`, `chat.send`, `chat.urgent`, `messages.send`, `checkin.scan`, `checkin.lookup`, `counts.read`, `incidents.report`, `incidents.receive`, `reports.export`, `competition.manage`, `scores.enter`.
- [x] Owner holds all permissions; Co-owner all except `event.transfer`; Admin all except `event.transfer` and `roles.manage`.
- [x] Finance holds `money.read`, `money.record`, `money.refund`, `budget.read`, `budget.edit`, `expenses.readAll`, `contributions.manage`, `participants.read`, `counts.read`, `reports.export`, `chat.send`.
- [x] Crew lead holds `tasks.manage`, `schedule.edit`, `updates.send`, `participants.read`, `participants.edit`, `money.dueAtDoor`, `counts.read`, `chat.send`, `chat.urgent`, `messages.send`, `incidents.report`, `incidents.receive`.
- [x] Crew member holds `updates.send`, `participants.read`, `money.dueAtDoor`, `counts.read`, `chat.send`, `incidents.report`, `incidents.receive`.
- [x] Volunteer holds `checkin.scan`, `checkin.lookup`, `money.dueAtDoor`, `incidents.report`, `chat.send`. Scorer holds `scores.enter`, `chat.send`. Sponsor and Participant hold `chat.send`.
- [x] Vendor holds none beyond Req 32. Observer holds none: read-only access to the event and published schedule.
- [x] Every preset includes `group.readOwn`, and every member can read the event and its published schedule. `group.editOwn` is granted to a group's contact and to linked adults in that group.
- [x] Organizers may edit presets per event and add custom roles. The data model supports this, and #67 adds the screens.
- [x] A callable recalculates `permissions` on the member document whenever a role or assignment changes. Clients cannot write it.
- [x] An idempotent admin script with a dry-run mode converts each event, preserving everyone's access and old data, including status and `involvedUids`, using the migration mapping above. #71 adds `budgetEstimate`.
- [x] A verification script compares every event's old arrays with its new members.
- [x] Callables that change membership write both the arrays and member documents from this item on, so rollback and verification stay accurate until the arrays are removed.
- [x] `createEvent` writes the owner's member document.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenarios H-01, GE-03, GAP-CRK-29, GAP-CON-30 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- Requirements: 25 (data), 26, 26a, 26b, 27, 34 (script)
- Technical Decisions: 2, 3, 7
- Testing Strategy: 2 (Migration)
- Scenarios: H-01, GE-03, GAP-CRK-29, GAP-CON-30
- Interview Ledger: L9

## Blocked by
- #48 Stage 1.1: Backend tests in CI and general acceptance suite
- #51 Stage 1.2: createEvent callable and no added strangers
- #59 Stage 1.3: Event configuration and settings screen
- #60 Stage 1.3: Status lifecycle
