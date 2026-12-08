# Pull request #345: feat(money): price groups added by hand, imported or at the door

- **State:** merged
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-08
- **Merged:** 2026-12-08
- **Branch:** `feat/added-group-fees`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/345

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #326 (Spec #321 Req 9, 11, 14; L37). PR 2b of the plan, implementing your decision that groups added by hand or imported get a quiet registration.

## What
- `functions/src/money/groupFees.ts`:
  - `priceGroupNow` prices one group in a transaction. A group added by hand or imported gets `registrations/added_{groupId}` (`kind` and `status` `added`, `contactUid: null`, `size`) holding the fee.
  - It skips events without prices, groups on an active personal RSVP link or with an RSVP registration (Req 14), and cancelled registrations.
  - It writes only when the fee actually changed.
- The quiet registration is never linked from the group: no `registrationId` or `registrationStatus` is mirrored. So it takes no places, the Registration summary doesn't count it, and the group and its people keep showing as "Added by organizer".
- Every linked-adult lookup skips it, so it's nobody's "my registration": `findMyRegistration`, `getMyRegistration`, `getRegistrationForm`, `updateRegistration`, `cancelRegistration` and `quoteFee`.
- `sendCompletionLink` turns it into the completion draft in place, keeping its money. Completing keeps the lines already priced.
- `onFeePeopleWritten` (participants trigger): when a person's group, category, status or sign-ups change, their group's fee follows. That covers people added at the door, imported, moved, removed or merged; a group moved between groups prices both.
- `onPricesSet` (event trigger): an event's first prices price every group already in it, registered or not, at that day's rules.

## Checks
- `npm run build`; `npm test`: Test Suites 117 passed, Tests 2,026 passed.
- New `functions/test/money/groupFees.test.ts` (10 tests):
  - added by hand, imported, at the door and removed
  - unchanged repeats, and edits that can't change a fee
  - no prices, and RSVP groups
  - linked adult and summary
  - completion in place
  - first prices

🤖 Generated with [Claude Code](https://claude.com/claude-code)
