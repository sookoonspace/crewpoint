# Issue #239: Stage 2A: Registration settings

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-24
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/239

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
The organizer's side of registration setup: `settings.registration` on the event and the **Event settings → Registration** screen holding the mode, capacity, deadline, review on or off, extra guests, sections and their order, built-in blocks, question conditions, the after-registration note and its replacement date, the role for people who register, the offer window and the slug, plus template defaults.

## Required context
- Spec #233 Req 3, 6, 8, 11 (slug), 16, 17–19 (configuration), 60 (role setting), 67; Technical Decision 1 (`settings.registration`, `eventSlugs`).
- Templates: `assets/templates/` (only place for event-specific words; `npm run gen:templates`), `createEvent`, saved templates (`saveAsTemplate`).
- Fields screen (`FieldsScreen`) stays the place to edit questions; `functions/src/shared/label_defaults.json` for RSVP / entry labels.
- Admin screen pattern: `AdminScaffold`, `AdminSaveBar` in `role_views.dart`.

## Acceptance criteria
- [x] `settings.registration` holds `mode` (open / invited), `deadline` (date and time in the event's time zone), `review`, `extraGuests`, `sections` (named, ordered, each listing field IDs), `blocks` (People with birth date or age only, Stay, Session choices, Waivers, Contact), `afterNote` and its replacement date, `registrationRoleId` and `offerHours` (default 72); `capacity` stays where it is.
- [x] A question's condition is a category, or one other answer's value; a condition cannot depend on a question that itself has a condition (validated on save).
- [x] The slug (letters, numbers and hyphens) is claimed through a callable writing `eventSlugs/{slug}`, unique across CrewPoint, with a clear message when taken.
- [x] Template defaults: open for Convention, Cricket tournament and Golf outing; invited for Wedding and Party; invited with personal links for Blank; templates set the registration words and role (for example Player). Saved templates keep the registration configuration.
- [x] **Event settings → Registration** edits all of the above with `event.manage`, following the Person form pattern; Fields keep their Fields screen.
- [x] Rules and role-matrix tests for `settings.registration` and `eventSlugs`; widget tests for the settings screen at 320 px with 200% text.
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 9
- Requirements: 3, 6, 8, 11, 16, 17, 18, 19, 60, 67
- Technical Decisions: 1
- Testing Strategy: 2, 3
- Interview Ledger: L5, L6, L16, L17

## Blocked by
None - ready to start
