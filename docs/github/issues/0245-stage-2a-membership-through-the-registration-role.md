# Issue #245: Stage 2A: Membership through the registration role

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-27
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/245

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
Submitting (or accepting a waitlist offer) makes the contact and each linked adult a member with the event's "role for people who register"; cancelling or merging away removes it.

## Required context
- Spec #233 Req 60–63; Technical Decision 10.
- Member documents (`events/{id}/members/{uid}`), `computePermissions`, `memberIds`/`adminIds` arrays, draft-event rule (plain members never in a draft).

## Acceptance criteria
- [ ] Submitting a registration, or accepting a waitlist offer, makes the contact and each linked adult a member with `registrationRoleId` (Participant by default); existing members keep their roles and gain this one (Req 60).
- [ ] Cancelling or merging away removes the registration role; the person stays a member only if they hold another role (Req 61).
- [ ] Personal RSVP links create no member until the guest signs in and is linked; children never become members (Req 62).
- [ ] Member documents are written only by the server, `permissions` comes from `computePermissions`, and the arrays stay in step (Req 63).
- [ ] Backend tests for each case, including an existing Admin who registers.
- [ ] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 14
- Requirements: 60, 61, 62, 63
- Technical Decisions: 10
- Testing Strategy: 2
- Interview Ledger: L17

## Blocked by
- #242
