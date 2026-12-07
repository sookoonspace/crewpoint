# Pull request #144: feat(participants): link accounts by verified email and anonymise on deletion

- **State:** merged
- **Opened:** 2026-11-10 by sookoonspace
- **Closed:** 2026-11-10
- **Merged:** 2026-11-10
- **Branch:** `feat/78-account-linking-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/144

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #78 (server side; the app follows in a second PR).

## What
- **`linkMyParticipants`** (Req 46, X-05): links a signed-in person whose **verified** email matches a participant's private email. One adult record links; two or more adults, or only children, open `events/{id}/linkRequests/{uid}` for an organizer. Never on a name, never a child. New people become Participants; existing members keep their roles. Access grows by their own group only. Drafts wait, ended and full events are skipped.
- **`resolveLinkRequest`**: an organizer (`participants.edit` + `participants.readPrivate`) links to a picked adult record, or to a group when only children matched, or marks it not a match.
- **Deletion** (Req 14a, Z-04): linked records become unnamed entries (age band, status, group, choice answers). While the event hasn't ended, a server-only HMAC match key of email and import ID stays in `participantKeys`, so a new account links back and a re-import refills the entry instead of duplicating. Children the person entered in their own group go unless another linked adult remains. Leftover member documents and link requests go.
- **Import**: a shared email is now allowed within one group (a family), still flagged across groups.
- **Rules**: a linked person reads their own record and private details; link requests need `participants.readPrivate`; `participantKeys` and `serverSecrets` are closed; only the server sets `anonymised`.
- Five collection-group field overrides; privacy policy updated (with a new *Counsel to confirm* note) and rebuilt.

Decisions are recorded in #44 (Req 14a, 46) and on #78.

## Tests
- functions `npm test`: 1,035 passed. New: `test/participants/*`, `test/account/participantDeletion.test.ts`, plan and runImport cases.
- Backend acceptance: new `test_acceptance/linking.test.ts` (X-05, Z-04) passes; the 8 red are existing unprotected gaps (N-*, S-01, S-03).

## Deploy
Not deployed. Needs functions, Firestore rules **and indexes**.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
