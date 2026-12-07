# Pull request #138: feat(events): add participants, groups and their rules

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/participants-backend`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/138

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #75 (server side). The roster and participant screens follow.

## What changes
- **Participants:** `events/{id}/participants/{pid}` holds `name`, `sortName`, `groupId` (optional), `isChild` and `status`. People may have no account.
  - `uid` (a linked account, #78) and `externalId` (#79 import) are server-only. Clients can neither set nor change them.
- **Private details:** a birth date (`YYYY-MM-DD`) lives in `participants/{pid}/private/details`. It is read with `participants.readPrivate` or by the group's linked adults, so a crew lead or volunteer cannot see it (Z-01).
- **Groups:** `events/{id}/groups/{gid}` holds `name`, `sortName` and `adultUids`, written only by:
  - `saveGroup`: create or rename.
  - `setGroupAdults`: set exactly who the linked adults are. It writes `groupIds` onto their member documents and grants `group.editOwn` while they are in any group (Req 26b).
  - `deleteGroup`: only when the group is empty; it unlinks the adults.
  - All three need `participants.edit`.
- **Rules (Req 40, 43):**
  - The roster needs `participants.read`.
  - People, children included, are added or edited with `participants.edit`, or by a linked adult for their own group. A linked adult cannot move someone out of it.
  - A linked adult reads only their own group, through `groupIds` on the member document, and lists with `groupId in` those IDs.
  - Archived events take no changes.
- **Leaving:** `removeEventMember` takes the person off any group's `adultUids`.
- **Index:** `participants (groupId, sortName)` for the group-filtered roster.
- **Role matrix:** new rows for the roster, adding people, private details and group writes.

## Tests
- `npm test`: 944 passed. `npm run build` passes.

## Not deployed
Ask before dev.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
