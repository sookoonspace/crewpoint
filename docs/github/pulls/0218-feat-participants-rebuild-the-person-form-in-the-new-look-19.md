# Pull request #218: feat(participants): rebuild the person form in the new look (#197)

- **State:** merged
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Merged:** 2026-11-18
- **Branch:** `feat/person-form-redesign`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/218

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #197 (Spec #186).

## What
- **Person form** (`people/:participantId`) rebuilt from design-system components to match the approved mockup:
  - **Details card:** name, the Child switch, and the group picker (clearable for organizers). The age band shows when a birth date sets it, otherwise category chips.
  - **Questions card:** single choice as chips, multiple choice as chips with ticks, yes or no side by side, number, text and date. Required questions get a red star and "Choose an answer." / "Enter an answer.".
  - **Private section:** a lock, the privacy note, the birth date (the platform's own picker, clearable) and private answers.
  - **Attendance:** in cards, with session switch rows.
  - **Save bar:** shows "N answers missing" next to Save. A failed save shows a red banner at the top. Remove is a quiet text button.
- **Behaviour unchanged:** who may read and write private details, the leave confirmation, `?group=`, `new`, the read-only and unnamed notes, the delete confirmation.
- **Guard test:** `participant_screen.dart` and `attendance_section.dart` (used only here) are off its not-yet-migrated list and pass on their own.
- **Small component additions:** `CpSelectField` can be cleared (`onClear`, `clearLabel`, `clearKey`), and both it and `CpDateField` take a `fieldKey` on the tappable part. `CpDateField` gets `enabled`. These have component tests and are noted in `design-system.md`, and the goldens are unchanged.
- **Dates:** they now show their year (`formatShortDate`, such as "May 1, 2020") here and on the group screen. The group screen had used a format without the year.

## Test changes (Testing Strategy 8)
Keys are kept, apart from these four test updates:
- `fields_journey_test`: diet is now a chip, so the test taps `people.answer.diet.Jain` instead of opening a dropdown. The required message is "Choose an answer.".
- `people_journey_test`: the birth date is shown formatted ("May 1, 2020"), not raw.
- `agenda_journey_test`: a session switch is now a `CpSwitchRow`, not a `SwitchListTile`.
- The existing 375 px, 200% text, dark-mode journey for this screen still passes, with 48 px targets.

## Checks
- `flutter analyze`, `dart run custom_lint`: no issues.
- `flutter test`: 1704 passed.
- Naming guardrail: green.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
