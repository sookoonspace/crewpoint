# Pull request #284: feat(registration): make registering a membership, and cancelling take it back

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/registration-membership`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/284

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #245.

## What

- **`applyRegistrationMembership`** (`functions/src/registration/membership.ts`): `read` before any write, then `write` with the status. It's the one place registration changes membership (Req 60–63, TD 10).
  - **`submitted`:** the contact and each of the group's `adultUids` become members with `registrationRoleId`. Existing members keep their roles and gain it; an Admin stays an Admin.
  - **`cancelled`:** takes back only what registering gave, recorded on the member document as `registrationGrant` (`roleId`, or null if they already held the role, and the `groupIds` keeping it). Someone left with no role leaves the event; `memberIds`, `adminIds` and `memberCount` follow.
  - Pending and waitlisted groups aren't members yet.
  - `permissions` always come from `computePermissions`; member documents stay server-only.
- **`MemberFields.registrationGrant`:** `memberDoc` and `rebuildMember` carry it, so role edits (`setMemberRoles`) keep it.
- **`submitRegistration`** uses the helper instead of its own membership code.
- **`cancelRegistration`** (new, by slug):
  - the family's own before the deadline (`byGroup`), or any registration by ID with `registrations.manage` (`byCommittee`);
  - frees a counted group's places, marks registration, group and people `cancelled`, logs it with the reason and previous status, and takes membership back;
  - refuses `alreadyCancelled`, and a family after the deadline (`closed`).
- **Later paths** call the same helper: accepting offers (#248), approval (#249), merging away (#250), linked adults (#251), and personal links only once a guest is linked (#252). Children never have accounts, so never become members this way.
- CLAUDE.md: membership.

## Tests

`membership.test.ts` (8):
- the contact joins with the registration role, the grant recorded;
- an existing Admin keeps Admin and gains it;
- a role edit keeps the grant;
- linked adults join through the helper;
- cancelling takes the role back and the person leaves; status, tally and log follow;
- an Admin who cancels stays Admin without the group;
- someone who held the role before keeps it;
- the committee cancels, others can't, a waitlisted group frees nothing, and cancelling twice is refused.

`npm test`: 1,630 passed (94 suites), including `appCallables` and the existing registration tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
