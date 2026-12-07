# Issue #242: Stage 2A: Register a group (form, review and submit)

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-26
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/242

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
The family-facing core: the form built from the event's sections and built-in blocks (People, Stay, Session choices with either/or, Contact), one-level conditions, the review page, an idempotent submit callable that checks capacity through `registrationTally/current` and waitlists whole groups, Participants written on first save, registration status mirrored onto groups and people, the confirmation screen and email, the after-registration note, and "my registration". No money anywhere.

## Required context
- Spec #233 Req 1, 2, 4, 4a, 7, 17–22, 25, 32, 32a, 33, 52 (confirmation), 71, 72; Technical Decisions 1, 2, 4, 9; Testing Strategy 1–4.
- Participants and private details (#75), custom fields and `AnswerInput` (#76), `GroupDraft` and `GroupEntryController` (Person form pattern), attendance `signUps`, `arrivalAt`/`departureAt` (#82), category rules (`category.dart`), `computeStats` (#83).
- Robot harnesses in `test/harness/`, robots in `test/robots/`; bounded pumps instead of `pumpAndSettle` over mirrors.

## Acceptance criteria
- [x] `registrations/{registrationId}` per Technical Decision 1 (`groupId`, `contactUid`, `status`, `submittedAt`, `updatedAt`, `waitlistPosition`, `cancelReason`, `mergedInto`, `duplicateOf`, `extraGuestsAllowed`, last `submissionId`); statuses `draft`, `submitted`, `pending` (only when review is on), `waitlisted`, `cancelled` with Req 4's effects.
- [x] Registering owns exactly one Group; its people are written as Participants on first save; a group of one hides group words (Req 1, 2).
- [x] The form renders sections in order with the enabled blocks: People (name and birth date, or age only; category worked out as today), Stay, Session choices (two by-sign-up sessions at the same time shown as one either/or choice, W-01), Contact (email and E.164 phone, private).
- [x] Conditions (category, or one answer's value) show and hide questions; hidden questions are never required and their answers are not saved. Pure evaluator built TDD with shared fixtures (Req 18).
- [x] Required questions and the People block are checked on Submit, with errors beside the field and a count at the top (Req 21); private answers and birth dates follow Stage 1 rules (Req 22).
- [x] Review page lists every person and answer with Edit per section, then Submit; the confirmation screen follows (Req 20).
- [x] Submit is a callable taking a `submissionId`; a repeat with the same ID returns the first result; in one transaction it reads and updates `registrationTally/current` (no Firestore count query); two submissions for the last places get them in turn and the one that no longer fits is waitlisted (Req 25, 32a, TD 4).
- [x] A group that would exceed capacity is waitlisted whole and sees "You're on the waitlist, number N" (Req 33).
- [ ] The server mirrors registration status onto the group and its people; confirmed counts (submitted plus organizer-added) drive sessions, agendas, exports and Counts; `pending` counts toward capacity only (Req 4a). *Done for the mirror, Counts and session counts (#275, #278). The roster export and agendas do not yet tell confirmed from waitlisted people: the export's status column is #249.*
- [x] The confirmation email lists who and what was registered with a link back to "my registration" (N-01), through #235's outbox.
- [x] Only `submitted` groups see the after-registration note, replaced after its date (Req 19, B-07, B-15).
- [x] `/e/:eventSlug/registration` shows "my registration" to the contact. No fee is shown anywhere (Req 7).
- [x] TDD for the allocator (whole groups, next group that fits), condition evaluation and either/or choices; backend tests for submit success, refusals, idempotency and the two-submit race on the emulators.
- [x] Robot journey: a family registers on an open event: event page, email sign-in (fake), sections, stays, session choices, review, submit, confirmation, "my registration"; and a full event waitlists a group.
- [x] Acceptance tests named by ID for the scenarios this delivers (B-01 to B-03, B-07, B-09, B-15, W-01, N-01), `scenarios.json` updated. *B-01, B-07, W-01 and N-01 pass; B-02, B-09 and B-15 are PARTIAL with tests; B-03 is PARTIAL. Arrival times (B-02) and meal opt-outs (B-03) moved to #244 by the owner.*
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 1, 7, 13
- Requirements: 1, 2, 4, 4a, 7, 17, 18, 19, 20, 21, 22, 25, 32, 32a, 33, 52, 71, 72
- Technical Decisions: 1, 2, 4, 9
- Testing Strategy: 1, 2, 3, 4, 6
- Interview Ledger: L1, L4, L6, L9, L18, L20, L26

## Blocked by
- #235
- #239
- #240
- #241
