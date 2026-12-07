# Pull request #146: feat(events): let organizers set invite expiry and preview invites

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/79-invite-link-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/146

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #79 (server side; the app follows in a second PR).

## What
- **`generateInviteCode`** takes `expiresAt` (milliseconds, 5 minutes to 400 days, so it can cover a registration period). Changing only the expiry keeps the code. Without it, the current expiry stays, and a new invite lasts 24 hours on Blank and Party (and events from before templates), or until the event starts on other templates, in the event's time zone (`inviteExpiry.ts`). Rotating, or a new role, replaces the code and keeps the expiry. Returns `{code, roleId, expiresAt}`.
- **`previewInvite`** (new): for `/join/:code`, a signed-in person sees the title, start, role name (custom roles included) and whether they can join: `open`/`reason` (`draft`, `ended`, `archived`), `full`, `alreadyMember`. Unknown or expired codes are `not-found`.
- `eventStartMs` exported from `eventStatus.ts`, used by `nextStatus` and the default expiry.

## Tests
- `npm test`: 1,051 passed. New `test/events/inviteExpiry.test.ts`, `test/events/inviteLink.test.ts`.
- New backend acceptance `test_acceptance/invite.test.ts` (GAP-CON-01: one link seats 30 people over a registration period; rotating revokes; drafts explained).

## Deploy
Not deployed. Needs functions.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
