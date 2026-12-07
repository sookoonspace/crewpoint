# Pull request #260: feat(events): let an event have several member invite links

- **State:** merged
- **Opened:** 2026-11-22 by sookoonspace
- **Closed:** 2026-11-23
- **Merged:** 2026-11-23
- **Branch:** `feat/invite-links`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/260

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #238 (Spec #233 Req 15; GAP-ANY-02, GAP-ANY-03).

## Summary
- **Several links per event.** Each link has its own role, expiry (same presets and 400-day cap as before) and optional single use, and each can be turned off on its own. New callables: `createInviteLink`, `updateInviteLink` (turn off, or change the expiry and keep the code) and `listInviteLinks`. `event_invites` stays closed to clients.
- **Single use.** `joinEvent` now reads the invite inside its transaction, so two people racing for a single-use link can't both join. Every join is counted (`uses`).
- **Why a link doesn't work.** `previewInvite` and `joinEvent` return `not-found` with `details.reason` (`expired`, `off` or `used`). The join page and the code-entry sheet show a matching message; older apps still show "invalid or expired".
- **Existing invites keep working.** Older codes read as active links that anyone can use until they expire. Expired codes are kept instead of deleted, so they can be listed.
- **Older apps.** `generateInviteCode` stays: it returns the newest usable link that anyone can use. Rotating or changing the role turns that link off, as older apps promise, and never touches the other links.
- **Removing someone** turns the event's usable links off instead of deleting them, so they stay listed.
- **App.** `AddMemberSheet` lists the links, usable ones first. Each shows its role, a state tag with icon, the link and code, expiry, single use and use count. Active links have Copy, Share, QR code, Change expiry and Turn off (with a confirmation). "New link" opens a form for role, expiry and single use. An event with no links gets a Participant link on opening, as before.
- **Strings.** The invite string group moves to the ARB files with Gujarati drafts (62 keys), and the Gujarati review PDF is regenerated to include them. The ARB placeholder test now ignores words inside plural branches.

## Tests
- Backend: pure `inviteState` tests; `inviteLinks.test.ts` covering create, list, join, single use (including a race), expiry, turn off, permissions, older codes, the older callable and member removal. Four older tests were updated from "deleted" to "kept or turned off". 1,440 tests pass.
- Acceptance: GAP-ANY-02 and GAP-ANY-03 added and marked finished. The Flutter and backend suites show only the planned gaps that are red on `main` too.
- App: `InviteLink` unit tests; the invite journey (a second, single-use link into another role, changing the expiry, turning a link off, used and expired links, offline retry, 320 px at 200% text in dark mode); join journey tests for used, turned-off and expired links. 1,749 tests pass. `flutter analyze`, custom_lint, cspell and the naming guardrail are clean.

## Deploy notes
Deploying to dev needs functions only; there are no rule or index changes. Deploy the functions before the web app, so the new sheet finds its callables.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
