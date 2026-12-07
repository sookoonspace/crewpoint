# Pull request #256: feat(mail): add the email outbox, Resend transport and allowed list

- **State:** merged
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-21
- **Merged:** 2026-11-21
- **Branch:** `feat/email-outbox`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/256

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Work Item #235 (Spec #233 Req 51, 51a, 53, 54):
- `functions/src/mail/`: `enqueueEmail` writes `mailOutbox/{id}`; `onMailQueued` renders the template (`templates/en.json`, `gu.json`) in the recipient's language with the event's words, refuses money values, checks `serverConfig/mail`, sends through `EmailTransport` and records `sent` / `failed` / `notSent` with a `reason` on the message, which is its delivery log.
- `ResendTransport` (plain `fetch`, idempotency key = message ID), `MockTransport` for tests, and `RefusingTransport` as the default under emulators and `demo-` projects (N-00).
- Outside `crewpoint-prod` only `allowedRecipients` are emailed ("Not sent: not on the dev allowed list"); nothing is sent until `deliveryEnabled` and `from` are set, which waits for the sending domain.
- A sent email can push too (new category `registration` on the existing event-updates channel).
- Rules: `mailOutbox` and `serverConfig` have no client access; role matrix and a rules test cover them.
- Docs: `docs/ops/email.md`, the Function Registry and CLAUDE.md. Also adds the local copy of the Stage 2A work items.

## Before deploying
`onMailQueued` declares the `RESEND_API_KEY` secret, so a functions deploy fails until it exists in that project (`firebase functions:secrets:set RESEND_API_KEY --project crewpoint-dev`).

## Tests
- `npm run build`, `npm test`: 74 suites, 1,338 tests passing.
- Backend acceptance: no finished scenario red (the red ones are Stage 3 notification gaps, unchanged).
- Naming guardrail passes.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
