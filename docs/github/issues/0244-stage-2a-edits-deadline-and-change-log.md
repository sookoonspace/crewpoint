# Issue #244: Stage 2A: Edits, deadline and change log

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-27
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/244

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
Free edits before the deadline, "Registration is closed" after it with what families can still do, a server-written change log for every change, and refusing extra people when there is no room.

## Required context
- Spec #233 Req 32a (adding people), 35, 36; B-06, B-13 in the convention test.
- `clockProvider` / injected `Clock`; `event.inZone` for times.

## Acceptance criteria
- [x] Before the deadline the contact edits their registration freely; every change writes `changes/{changeId}` (server only) with who, when, which field, and before and after values; `registrations.manage` reads the log (Req 36, B-06). The change-log diff is pure and built TDD.
- [x] After the deadline (a date and time in the event's time zone) the link shows "Registration is closed" with the organizer's contact line; new submissions are refused; families can still view their registration, accept waivers and update contact details; other changes are refused (Req 35, B-13). *Accepting waivers after the deadline comes with the waivers themselves (#246). Committee changes after the deadline are #249, so B-06 and B-13 are PARTIAL until then.*
- [x] Adding people to a submitted group with no room is refused with "There's no room to add more people. Please contact the organizer." and the group's existing places are kept (Req 32a).
- [x] Arrival and departure **times**, not only days, on the form's Stay step (and when editing), in the event's time zone, so someone arriving Saturday 11:00am is left out of Friday's meals and Saturday breakfast (B-02; moved from #242 by the owner, Nov 26, 2026).
- [x] Per-person **meal opt-outs** on the form (and when editing) for sessions everyone attends, written to Stage 1's `optOuts` and checked by the server, so Jaya opting out of M2 is not counted for it (B-03; moved from #242 by the owner, Nov 26, 2026).
- [x] Backend tests with an injected clock for before and after the deadline; widget test for the closed state.
- [x] Acceptance tests B-02, B-03, B-06 and B-13 named by ID; B-02 and B-03 move from PARTIAL to PASS in `scenarios.json`.
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 2, 12
- Requirements: 32a, 35, 36
- Testing Strategy: 1, 2, 6
- Interview Ledger: L9, L26

## Blocked by
- #242
