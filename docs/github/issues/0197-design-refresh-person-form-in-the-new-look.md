# Issue #197: Design refresh: Person form in the new look

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/197

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #186

## What to build
The single-person form, kept for quick edits and single additions, rebuilt from the form components to match the approved Person form mockup, which every other form then follows.

## Required context
- Spec #186 Req 8, 40.
- `lib/app/features/participants/presentation/participant_screen.dart`, `AttendanceSection`, `FieldAnswerInput`, `GroupPickerSheet`.
- Approved Person form mockup in `docs/design/mockups/`.
- Existing journeys under `test/journeys/` that drive the person form.

## Acceptance criteria
- [x] The form matches the mockup for every field type: text, adult or child, date, group picker, single and multiple choice, yes or no, custom questions, private section, save bar and error states.
- [x] Behaviour is unchanged: who may read and write private details, leave confirmation, `?group=` start, `new` to add.
- [x] The screens use only design-system components and tokens (Req 14); their files are removed from the guard test's temporary list.
- [x] Existing journey tests keep passing, with selectors changed only where a widget's key must change (Testing Strategy 8); every new interactive widget has a `domain.feature.action` key.
- [x] Quality floor (Req 45, 46): tap targets at least 48 px, text at 200% without clipping, dark mode works, status shows icon and colour together, all text through `context.strings`, general concepts through `event.words`, naming guardrail passes.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass, using seams and fakes only; no test initialises Firebase or touches a real project.
- [x] Merges after CI; reaches dev only with the owner's approval for that deploy. Stg and prod wait (Spec Req 3).

## Covers
- Requirements: 8, 14, 40, 45, 46
- Testing Strategy: 8, 9
- Interview Ledger: L2, L4

## Blocked by
#193
