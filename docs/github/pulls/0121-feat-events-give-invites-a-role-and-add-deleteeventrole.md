# Pull request #121: feat(events): give invites a role and add deleteEventRole

- **State:** merged
- **Opened:** 2026-11-06 by sookoonspace
- **Closed:** 2026-11-06
- **Merged:** 2026-11-06
- **Branch:** `feat/invite-roles`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/121

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #67 (Stage 1.4 role screens), part 1 of 2: the backend. The screens follow in part 2.

## What
- **Invites carry a role** (Req 31, L19, GAP-ANY-33).
  - `generateInviteCode` takes an optional `roleId` and returns `{code, roleId}`.
  - An event still has one active invite:
    - No role given returns the active invite with its role.
    - The same role keeps the code.
    - A different role replaces the code, so an old code never grants the new role.
    - `rotate: true` changes the code and keeps the role.
  - Inviting into any role other than Participant needs `roles.manage`, since joining assigns it. Nobody can be invited as Owner.
  - It now runs in one transaction. The self-heal for duplicate codes is kept.
- **`joinEvent` applies the invite's role** and keeps `adminIds` in step. Invites from before roles, or a role removed since, give Participant.
- **`deleteEventRole`:** resets an edited preset, recalculating its holders, or deletes a custom role nobody holds.
- **`functions/src/shared/role_presets.json`:** the catalogue and presets, written from `permissions.ts` by `npm run gen:roles`. A test fails if the JSON falls behind. The app will read this file, so its role screens show exactly what the server grants.
- Registry and CLAUDE.md updated.

## Notes
- **Admins and invites:** an Admin (no `roles.manage`) asking for the plain invite while the active one carries another role is refused. They can replace it with a Participant invite. That limit comes from having one invite per event in Stage 1 (L19).
- **Bug caught on the way:** a permission check that threw inside `Promise.all` left transaction reads running. Those failed later inside unrelated tests, so the failures moved between tests from run to run. Checks now run after the reads.
- **Not deployed:** dev needs these functions before the role screens can be used there. I'll ask before deploying.

## Tests
- `npm test`: 588 passed, twice in a row.
- Acceptance: the new GAP-ANY-33 test passes. The other failures are the planned gaps from before.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
