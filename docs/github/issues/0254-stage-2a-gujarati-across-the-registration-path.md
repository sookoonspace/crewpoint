# Issue #254: Stage 2A: Gujarati across the registration path

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-12-06
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/254

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
Every screen and email on the registration path in Gujarati, organizers entering the event's own words in both languages, and the Gujarati robot journey.

## Required context
- Spec #233 Req 57, 58; Testing Strategy 4.
- ARB pipeline and spelling list from #236; the owner reviews the Gujarati (#255).

## Acceptance criteria
- [x] Every registration-path screen and email is translated: event page, sign-in, form, review, confirmation, "my registration", family invites, RSVP links, waitlist offers and the 2A emails; other screens stay English (Req 57).
- [x] Organizers enter the event's own words in both languages (labels, section names, field labels and options, waiver text, the after-registration note); missing Gujarati falls back to English (Req 58).
- [x] The spelling-list CI check passes on all new strings.
- [x] Robot journey: the registration path in Gujarati, end to end.
- [x] Acceptance tests U-03 and A-03 named by ID.
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 8
- Requirements: 57, 58
- Testing Strategy: 4, 6
- Interview Ledger: L13

## Blocked by
- #236
- #240
- #241
- #242
- #243
- #244
- #246
- #248
- #251
- #252
- #253

## Comments

### sookoonspace on 2026-12-06

Merged in four parts (event words, organizers' own text, event name and description, the end-to-end journey) and deployed to crewpoint-dev from f7d2b5e with the owner's approval. Stg and prod untouched. The owner's Gujarati wording review and the manual device checks stay with #255.
