# Pull request #116: feat(events): add permissions, presets and member documents

- **State:** merged
- **Opened:** 2026-11-06 by sookoonspace
- **Closed:** 2026-11-06
- **Merged:** 2026-11-06
- **Branch:** `feat/permissions-member-docs`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/116

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #65 (Stage 1.4, Req 25–27, 34 script).

## What
- **Catalogue and presets** (`functions/src/events/permissions.ts`): the 33 permissions and the 12 presets, exactly as in Req 26a. Every preset includes `group.readOwn`, as Req 26b says, so Vendor and Observer hold only that. `computePermissions` takes the union of roles in catalogue order. Each role uses the event's own `roles/{roleId}` document first, then the built-in preset. A group contact gets `group.editOwn` through an `editsOwnGroup` flag, which #75 fills in.
- **Member documents** (`events/{id}/members/{uid}`): hold `uid`, `roleIds`, `crewIds`, `permissions`, `participantId` and `joinedAt`, and only the server writes them.
  - Membership callables now write both the arrays and member documents. `createEvent` writes the Owner, `joinEvent` a Participant, and `removeEventMember` deletes the document.
  - `promoteToAdmin` and `demoteAdmin` swap Participant and Admin, and now run in a transaction.
  - `deleteUserAccount` deletes the person's documents, and the next owner takes the Owner role.
- **New callables** that recalculate `permissions`:
  - `setMemberRoles` needs `roles.manage`. The Owner role moves only by transfer, `adminIds` stays in step, drafts keep only admin-level members (L23), and archived events are refused.
  - `saveEventRole` saves an edited preset or a custom role, then recalculates everyone holding it. The Owner role can't be edited, and permissions must come from the catalogue.
- **Rules**: event members can read `members` and `roles`. No client can write either, not even the owner.
- **`scripts/migrateToMembers.ts`**: a dry run unless `--write`, and idempotent. It keeps the arrays, and changes these:
  - **Member documents**: created with the creator as Owner, admins as Admin and everyone else as Participant, with `joinedAt` set to the event's creation time.
  - **Status**: mapped through `mapLegacyStatus`, with old end dates counted to the end of that day.
  - **Counts and expenses**: `memberCount` is set, and older expenses get `involvedUids`.
  - **Dates**: an event takes the creator's stored zone when it has none, and its dates become midnight UTC on the day they showed there, with `dateOnly`. With no zone known, the dates are left alone and counted as `unknownZones` in the report.
- **`scripts/verifyMembers.ts`**: compares arrays and member documents, covering missing or extra documents, the owner and admins out of step, stale permissions and a wrong `memberCount`. It exits with 1 on any mismatch.

## Not in this item
- Reads, rules and UI still use the arrays. #66 moves them to permissions and runs the scripts on dev and stg.
- The role screens are #67. H-01, GE-03, GAP-CRK-29 and GAP-CON-30 have acceptance tests for their data parts, but stay off the finished list until #67.
- `budgetEstimate` is added to the migration by #71.

## Tests
- Permission logic, member documents, both callables, rules and both scripts were written test first, one behaviour at a time, with these exceptions:
  - The four `saveEventRole` guard tests were added together.
  - A few tests passed straight away because the code already covered them: the dry run, idempotency, and custom roles in `setMemberRoles`.
- A Dart test checks that older task due dates read as the right day once an event has its creator's zone.
- `npm run build` clean. `npm test`: 548 passed. Backend acceptance suite: the same 12 planned failures as before, and the new tests pass. `flutter analyze` clean.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
