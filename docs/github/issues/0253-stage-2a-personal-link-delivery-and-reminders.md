# Issue #253: Stage 2A: Personal link delivery and reminders

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-12-06
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/253

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
Getting personal links to guests: create one or all, the invitation email, copy, share sheet, QR and CSV export, Not sent / Sent / Opened / Answered tracking, and "Remind those who haven't answered".

## Required context
- Spec #233 Req 13b, 50, 52 (RSVP invitation, reminder).
- `IShareSheet` from #251 (create it here if 17 has not landed); `qrRendererProvider`; CSV via `neutraliseCsvCell`.

## Acceptance criteria
- [x] `registrations.manage` creates a link for one group from its detail, or "Create links for all invited groups" from the Registration summary; groups with a link keep it.
- [x] The invitation email (event name, date, button to the link) goes to one group or every group with an email not yet sent one, through the outbox.
- [x] Each group offers copy link, the share sheet and a QR code; a CSV export lists group name, contact and link.
- [x] Each invited group shows **Not sent**, **Sent**, **Opened** or **Answered** (`registrationLinks` delivery state), filterable on the Registration summary.
- [x] "Remind those who haven't answered" emails parties with no answer (Req 50, WE-02).
- [x] No SMS is sent by CrewPoint.
- [x] Widget tests for the link actions; backend tests for bulk creation, invitation sends and state changes.
- [x] Acceptance test WE-02 named by ID.
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 6
- Requirements: 13b, 50, 52
- Testing Strategy: 2, 3, 6
- Interview Ledger: L15, L22, L30

## Blocked by
- #252
- #235
