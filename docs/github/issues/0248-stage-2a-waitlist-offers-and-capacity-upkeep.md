# Issue #248: Stage 2A: Waitlist offers and capacity upkeep

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-27
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/248

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
Offers that hold their places when places free up, Accept and No thanks on "my registration", expiry every 15 minutes, skipped groups keeping their number, organizer withdraw, extend and offer by hand, lowering capacity without removing anyone, and a nightly recount of the tally.

## Required context
- Spec #233 Req 32, 32a, 34, 52 (offer); Technical Decision 11; Testing Strategy 1, 2, 4.
- Scheduled functions pattern: `onCountsScheduled`, `onEventStatusScheduled`; injected `Clock`.

## Acceptance criteria
- [x] When places free up, the first waitlisted group that fits is offered them by email and push for `offerHours` (72 by default); the offer holds its places in the tally; several offers can be open at once.
- [x] The offer email's **Accept my place** opens "my registration" (signing in if needed), showing "A place is available for your group until {date and time}" in the event's time zone with **Accept** and **No thanks**.
- [x] Accepting makes the registration `submitted` and sends the confirmation; **No thanks**, after a confirm, takes the group off the waitlist and offers the places onward at once.
- [x] A scheduled function every 15 minutes expires late offers, offers the places onward and emails "Your offer has expired"; the group moves to the end of the queue.
- [x] A larger group skipped because it did not fit keeps its position.
- [x] Organizers see open offers with expiry on the waitlist (queue order, "Offer a place") and can withdraw or extend one; no automatic offers after the deadline.
- [x] Lowering capacity below places used removes nobody and shows how far over the event is; a nightly recount corrects tally drift and logs the correction.
- [x] TDD for the allocator (skips, several offers, expiry) with an injected clock; emulator test of acceptance racing expiry; robot journey: a full event waitlists a group, a cancellation offers the place, and the group accepts.
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 10
- Requirements: 32, 32a, 34, 52, 65
- Technical Decisions: 11
- Testing Strategy: 1, 2, 4
- Interview Ledger: L9, L26, L29

## Blocked by
- #242
- #235

## Comments

### sookoonspace on 2026-11-27

Reopened: #289 closed this by mistake (its description mentioned the next PR closing it). The server half is in #289; the app half (Accept and No thanks on my registration, the organizer's waitlist, the over-capacity line, the journey test) is still to do.
