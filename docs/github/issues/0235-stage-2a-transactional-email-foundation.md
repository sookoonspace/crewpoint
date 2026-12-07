# Issue #235: Stage 2A: Transactional email foundation

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-21
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/235

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
The server side of 2A's email: a server-written outbox, an `EmailTransport` interface with one provider implementation (Resend or Postmark, chosen here by simple API and free tier) and a mock, a function that sends each outbox message, a delivery log with status per message, templates rendered on the server in the recipient's language with the event's words and no money amounts, push alongside email where the recipient has the app, and the dev and staging allowed list. Later Work Items add their own messages on top of this.

## Required context
- Spec #233 Req 51, 51a, 53, 54; Technical Decision 6; Testing Strategy 2 and 7.
- Push path: `functions/src/notifications/` (`sendCategorizedPush`, recipients read 300 at a time with `getAll`).
- Secrets: Secret Manager, like `serverSecrets` usage; never in the app or `.env*`.
- The sending domain is an Open Question: it blocks only turning on real delivery, needed by early January (L33).

## Acceptance criteria
- [x] Clients cannot write the outbox or delivery log (rules tests); only server code enqueues messages.
- [x] `EmailTransport` has a provider implementation and a mock; the provider API key is a Secret Manager secret.
- [x] Each message is rendered from a server template in the recipient's language (English or Gujarati), using `resolveLabel` for event words, with no money amounts (Req 53).
- [x] The delivery log records a status per message (queued, sent, failed, not sent).
- [x] Dev and staging send only to an allowed list kept in a server setting; any other recipient is logged as "Not sent: not on the dev allowed list". Only prod sends to everyone (Req 51a).
- [x] Real delivery stays off in every flavor until the sending domain's SPF, DKIM and DMARC are in place; a flag turns it on.
- [x] Push is sent alongside email where the recipient has the app, through the existing push path (Req 54); email-only users still get every email (N-22).
- [x] Backend tests: outbox written with the right recipient, language and template; sent only through the mock transport; N-00 proves no real email can be sent from tests.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 13
- Requirements: 51, 51a, 53, 54
- Technical Decisions: 6
- Testing Strategy: 2, 7
- Interview Ledger: L11, L33

## Blocked by
None - ready to start
