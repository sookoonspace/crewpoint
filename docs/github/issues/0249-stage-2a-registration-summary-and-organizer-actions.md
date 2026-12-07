# Issue #249: Stage 2A: Registration summary and organizer actions

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-29
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/249

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
The committee's view: a Registration hub entry and summary with status and not-yet-confirmed counts linking to follow-up lists, a Counts line, People filters by status, the group detail's registration actions, the over-capacity warning, the closing reminder, "complete your registration" links and the roster export's new columns.

## Required context
- Spec #233 Req 4 (pending), 4a (display), 5, 37, 52 (closing reminder), 64–66, 68.
- `RosterScreen`, `rosterFiltersProvider`, `GroupSheet`, `CountsScreen`, `exportRoster`, `neutraliseCsvCell` / `toCsv`; `registrations.manage` permission.

## Acceptance criteria
- [x] The event home shows **Registration** to `registrations.manage`; the summary shows counts by status (submitted, pending review, waitlisted, cancelled, drafts not yet sent), not-yet-confirmed counts in groups and people (drafts, pending, waitlisted, Maybe, not answered) each opening its follow-up list, capacity used, the deadline, and the public link and QR with copy and share (Req 64, 4a). *The RSVP counts (Maybe, not answered) come with personal links (#252).*
- [x] Counts shows a line of not-yet-confirmed totals (Req 4a).
- [x] People gains filters for registration status and each group row shows its status as a tag (Req 65).
- [x] A group's detail shows status, change log, contact and linked adults, waiver acceptances per person, and actions approve (when review is on), waitlist, cancel, reinstate, resend confirmation and send a "complete your registration" link, which attaches a registration to an organizer-added group (Req 5, 66).
- [x] `registrations.manage` can add, edit, approve, waitlist, cancel and reinstate at any time, including after the deadline; going over capacity shows a warning they must confirm (Req 37, B-12).
- [x] A closing reminder is sent by hand by email (Req 52).
- [x] The roster export adds registration status, contact, submitted date and waiver acceptances per person (Req 68).
- [x] Widget tests for the summary at 320 px with 200% text; backend tests for each action's permission and refusal paths.
- [x] Acceptance tests B-12 and B-16 named by ID. *Both pass; B-12 stays PARTIAL for walk-ins at the door (Stage 5) and B-16 for drawings (later stage); People still lists cancelled people for the committee, tagged and filterable.*
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 11
- Requirements: 4, 4a, 5, 37, 52, 64, 65, 66, 68
- Testing Strategy: 2, 3, 6
- Interview Ledger: L16, L20

## Blocked by
- #242
- #235
