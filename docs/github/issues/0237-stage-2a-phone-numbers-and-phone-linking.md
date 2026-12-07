# Issue #237: Stage 2A: Phone numbers and phone linking

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-22
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/237

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
Store phone numbers in international (E.164) form in private details wherever they come from (forms, imports, organizer edits), and extend Stage 1 account linking so a verified phone number links as a verified email does, including the HMAC keys used to link back after an account is deleted.

## Required context
- Spec #233 Req 13 (linking bullets) and Req 17 (Contact); Technical Decision 5; Testing Strategy 1.
- `functions/src/participants/linking.ts` (pure), `linkMyParticipants`, `participants/accountData.ts`, `participantKeys`, `serverSecrets/participantKeys`.
- Import mapping: `functions/src/imports/plan.ts`; app: `accountLinkerProvider`, `AccountLinkListener`.

## Acceptance criteria
- [x] A pure phone normaliser turns entered numbers into E.164 (with the event's default country when no prefix is given) and rejects invalid ones; used by the form's Contact, imports and the person form.
- [x] `linkMyParticipants` matches the token's verified `phone_number` against private-details phone numbers under the same rules as email: exactly one adult record links; two or more adults, or only children, open `linkRequests/{uid}`; never a child, never by name.
- [x] `participantKeys` also keeps an HMAC key of the phone, so a deleted account's number links back and a re-import refills the entry.
- [x] The app calls linking for a phone-verified account as it does for a verified email.
- [x] Shared linking cases (fixtures) add phone matches, mixed email-and-phone matches and badly formatted numbers; TDD for the normaliser and matcher, one failing test at a time.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- Requirements: 13, 17
- Technical Decisions: 5
- Testing Strategy: 1, 2
- Interview Ledger: L24

## Blocked by
None - ready to start
