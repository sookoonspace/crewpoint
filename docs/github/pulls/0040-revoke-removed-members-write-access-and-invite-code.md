# Pull request #40: Revoke removed members' write access and invite code

- **State:** merged
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-03
- **Merged:** 2026-11-03
- **Branch:** `fix/removed-member-access`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/40

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Removing someone from an event didn't fully remove them. Their old records kept giving them write access, and they could rejoin straight away with the same code. Found by the convention acceptance tests.

| A removed member could | Now |
|---|---|
| Edit or delete their old expenses | Denied |
| Delete their old messages | Denied |
| Edit tasks assigned to them, or delete tasks they created | Denied |
| Change checklists on those tasks | Denied |
| Complete an assigned task (`markTaskComplete`) | Denied |
| Dispute a settlement they were part of (`disputeSettlement`) | Denied |
| Rejoin with the invite code that was active | Code deleted |

## Changes
- `firestore.rules`: every subcollection write granted through `payerId`, `senderId`, `assigneeId` or `createdBy` now also requires current membership. Those fields outlive membership, which caused this.
- `removeEventMember`: when an admin removes someone, the event's invite codes are deleted in the same batch as the removal.
- `markTaskComplete`, `disputeSettlement`: require current membership.
- `docs/ops/backups-and-alerts.md`: proposed setup for backups, recovery, budgets and outage alerts. **Nothing in it has been run.** It needs owner approval because it changes live projects and costs money.

## Behaviour to review
- **Invite codes rotate on removal.** Anyone holding the old code needs the new one. I chose this over a permanent blocklist because it needs no schema change and admins can still re-invite someone. Leaving voluntarily keeps the code. A removed person could still rejoin if someone shares the new code with them.
- **Removed members can no longer dispute a settlement.** An admin can still delete the record if a dispute comes up later.

## Not in this PR
- Removal leaves `assigneeId` on the person's tasks. They can't act on them now, but the tasks stay assigned until someone reassigns them.
- Other permission gaps: all members can read all money, and any signed-in user can read payment handles. Those need the role work.

## Deploy
This needs `firebase deploy --only firestore:rules,functions` after merge, starting with dev. The app needs no release. **Not deployed yet.** CI only typechecks functions, so the test results below are from a local run.

## Test plan
- [x] Wrote the regression tests first: 11 failed before the fix, while the three that protect normal behaviour already passed
- [x] `npm test` in `functions/`: 169 passed, 0 failed, under the emulator
- [x] `npm run build`
- [ ] After deploying to dev, remove a test member and confirm the old code fails and a new code works

🤖 Generated with [Claude Code](https://claude.com/claude-code)
