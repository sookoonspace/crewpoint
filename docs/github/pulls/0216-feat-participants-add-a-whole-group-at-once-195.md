# Pull request #216: feat(participants): add a whole group at once (#195)

- **State:** merged
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Merged:** 2026-11-18
- **Branch:** `feat/group-entry`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/216

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #195 (Spec #186). The first real screen in the new look.

## What
- **Entry points:**
  - People's "+" now offers "Add person" or "Add {group}" to anyone with `participants.edit`. A linked adult's "+" still adds one person.
  - A group's sheet gets "Add people".
  - Both open `people/group-entry` (with `?group=` for an existing group). Labels use `event.words`.
- **Screen:**
  - The group name (shown, not edited, for an existing group), then the group's questions.
  - One `PersonCard` per person: name, Adult or Child, a child's birth date (with the age band it sets) or an adult's private email, then their answers inline as chips or segmented choices.
  - "Same answers as {previous name}" on every card after the first.
  - Two empty cards to start, "Add another person", remove buttons, at most 20 people. Empty cards are ignored, and "Add at least one person" when nobody is named.
- **Draft and save (written test first):**
  - `GroupDraft` (pure) holds the draft and its checks.
  - `GroupEntryController` (a screen-scoped `Notifier`) runs `saveGroup`, then `saveGroupAnswers`, then `ParticipantRepository.saveNewPeople`, which writes everyone and their private details in one batch. It computes `sortName`, `filterTags` and `categoryId` the way the person form does.
  - IDs are fixed when the screen opens. Finished steps are skipped on retry, so there are no duplicates.
  - An existing group's answers are saved only if they changed, so answers that weren't loaded are never wiped.
  - Failures say which step didn't save and keep everything typed.
- **Connectivity seam:** `IConnectivity` (`FirestoreConnectivity`) asks the server for `config/app`, with no new plugin. Offline, Save shows "You're offline. Connect to save this {group}." and sends nothing. While saving, Save shows progress and ignores taps.
- After saving, the screen returns to People filtered to the group, with "{Group} added with N people" or "N people added to {group}". Leaving with anything entered asks first.
- **Choice chips** now have a 48 px tap area: a transparent margin around the chip also takes taps. The choices goldens were regenerated on Linux.

## Tests
- Unit: 19 for `GroupDraft` and 9 for the controller. They cover draft rules, empty cards, the 20 cap, "Same answers as", required checks, the save order, retry without duplicates, offline refusal, a second tap, re-sending changed group details, and existing groups.
- Robot journeys (`test/journeys/group_entry_journey_test.dart`):
  - A new group of several people with answers, including "Same answers as".
  - Adding to an existing group from its sheet.
  - A failed batch kept and retried without duplicates.
  - Offline.
  - A second tap on Save.
  - Leaving with entries.
  - Closing the dialog, screen and add sheet with the keyboard up (#185).
  - 375 px at 200% text in dark mode, with 48 px targets.

Linked adults ("Your {group}", "Edit answers") are #196.

## Checks
- `flutter analyze`, `dart run custom_lint`: no issues.
- `flutter test`: 1691 passed.
- Naming guardrail: green.
- No rules changed, so no `npm test`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
