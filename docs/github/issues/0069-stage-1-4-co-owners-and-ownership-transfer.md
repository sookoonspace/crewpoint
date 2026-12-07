# Issue #69: Stage 1.4: Co-owners and ownership transfer

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-08
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/69

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Add co-owners, confirmed transfer and return of ownership, and automatic succession when an owner deletes their account.

## Required context
- `functions/src/account/deleteUserAccount.ts`. Ownership uses server transactions (Req 76).
- Since #59, `organizerId` follows ownership when an account is deleted (`anonymizeUserInEvent`, using `ensurePersonalOrganizer`). Ownership transfer must move it the same way, and #66 must stop permission checks using `creatorId`.

## Acceptance criteria
- [x] An event has one Owner and any number of Co-owners.
- [x] Ownership can be transferred to anyone in the event, whatever their role, needs confirmation by the new owner, and can be returned the same way. The old owner becomes a Co-owner.
- [x] An event always has an Owner.
- [x] A Transfer ownership screen at the `transfer` route has loading, empty, error and permission-denied states.
- [x] When an owner deletes their account, ownership passes automatically to a Co-owner, or else the longest-standing Admin, or else the longest-standing member. This is the one exception to the confirmation.
- [x] An event with no other members is deleted.
- [x] Owners can leave once they have transferred ownership, per Req 17.
- [x] A robot journey transfers ownership and returns it.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenarios WE-07, WE-10, GAP-WED-32, GAP-ANY-31 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 9
- Requirements: 14b, 30, 33 (Transfer ownership), 78a (`transfer`)
- Testing Strategy: 2 (Robot journeys)
- Scenarios: WE-07, WE-10, GAP-WED-32, GAP-ANY-31

## Blocked by
- #66 Stage 1.4: Cutover to permissions

## Comments

### sookoonspace on 2026-11-08

Owner decisions (2026-11-07):
- There is always exactly one Owner. The Owner cannot leave until ownership is handed on.
- Ownership can go to anyone in the event, whatever their role (for example a Participant), who must accept it.
- An Admin, including the last Admin, can always leave. The Owner already holds every Admin permission, so the event is never left without someone to assign new Admins or Co-owners. The warning from #123 stays: it tells the leaving Admin who will be left, and never blocks.
Still open for this item: what role the old owner keeps after a transfer.

### sookoonspace on 2026-11-08

Owner decision (2026-11-07): after a transfer, the old owner becomes a Co-owner.

### sookoonspace on 2026-11-08

Done in #127 (offer, accept and cancel callables, Req 14b succession) and #128 (Transfer ownership screen and offer banner). WE-07, WE-10, GAP-WED-32 and GAP-ANY-31 are on the finished list. Not deployed to dev yet.
