# Issue #247: Stage 2A: Photo consent

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-27
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/247

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
A built-in photo and video consent yes/no per person, a `photoConsent.read` permission, a Convention "Photographer" role, a server-kept list of who said no or hasn't answered, and a Photo consent screen.

## Required context
- Spec #233 Req 30; Technical Decisions 1 and 12; Testing Strategy 2.
- Permission catalogue in `functions/src/events/permissions.ts`, presets via `npm run gen:roles` (`role_presets.json`), `roleMatrix.test.ts`; Convention template in `assets/templates/`.

## Acceptance criteria
- [x] Photo and video consent is a built-in yes/no per person on the form, unanswered by default, answered by a guardian for children, stored in private details.
- [x] `photoConsent.read` joins the catalogue; Owner, Co-owner and Admin hold it; organizers can grant it to any role. The Convention template adds a "Photographer" role with only it and the basic read permissions.
- [x] The server rebuilds `photoConsent/current` whenever an answer changes; it holds only name, group name and age band, marked **No** or **Not answered**; readable only with `photoConsent.read`.
- [x] A **Photo consent** screen (hub entry only for `photoConsent.read`) shows "Said no" and "Not answered yet" with a name search and a note to treat "Not answered" as no.
- [x] Counts show Yes, No and Not answered totals.
- [x] Rules test: `photoConsent.read` alone reads neither private details nor the roster; role-matrix entry for the new path; the list updates when a guardian changes an answer.
- [x] Acceptance test Z-02 named by ID.
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 5
- Requirements: 30
- Technical Decisions: 1, 12
- Testing Strategy: 2, 6
- Interview Ledger: L7, L27

## Blocked by
- #242
