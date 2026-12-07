# Issue #238: Stage 2A: Several member invite links

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-23
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/238

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
Replace today's one active invite per event with several member invite links, each with its own role, expiry and an optional single-use setting. Existing invites keep working.

## Required context
- Spec #233 Req 15; GAP-ANY-02, GAP-ANY-03 in `docs/guide/GAPS.md`.
- `event_invites/{code}`, `generateInviteCode`, `joinEvent`, `previewInvite`, `functions/src/events/inviteExpiry.ts`, `AddMemberSheet`, `dashboard/domain/models/invite.dart`.

## Acceptance criteria
- [x] `members.manage` can create several invite links per event, each with a role, an expiry (same presets and 400-day cap as today) and an optional single-use setting; each can be turned off on its own.
- [x] A single-use link stops working after one successful join; `previewInvite` explains why a used, expired or turned-off link cannot be used.
- [x] Existing `event_invites` codes keep working unchanged.
- [x] `AddMemberSheet` lists the event's links with role, expiry, use state, copy, QR and turn off.
- [x] Backend tests for create, join, single use, expiry and turn-off; journey test for creating a second link with a different role.
- [x] Acceptance tests GAP-ANY-02 and GAP-ANY-03 named by ID.
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- Requirements: 15
- Testing Strategy: 2, 4, 6
- Interview Ledger: L19

## Blocked by
None - ready to start
