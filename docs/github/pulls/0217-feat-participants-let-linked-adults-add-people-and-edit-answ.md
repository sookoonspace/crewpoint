# Pull request #217: feat(participants): let linked adults add people and edit answers (#196)

- **State:** merged
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Merged:** 2026-11-18
- **Branch:** `feat/group-edit-answers`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/217

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #196 (Spec #186).

## What
- **Linked adults:** People shows a **"Your {group}"** header for each group they're linked to, with **Add people** and **Edit answers**.
  - Their "+" still adds one person, so they never see "Add {group}".
  - They have no group sheet, so they can't rename the group, change its adults, delete it, or change invitations.
- **Edit answers:** opens `people/group-entry?group=…&mode=edit`.
  - It shows the group's answers and one filled-in card per active person, and new people can join.
  - Saving runs as one save, with the same retry, offline and double-tap rules as adding. People already saved can't be removed here.
  - Organizers with `participants.edit` get **Edit answers** on the group sheet.
- **What gets written (written test first):**
  - Only people who changed are written, and only in what the screen edits. Their stay, sessions and creator stay as they were.
  - Private details are shown and written only for someone allowed to read them (a linked adult of the group is). An adult's hidden birth date and a child's imported email are kept.
- **Rules:** unchanged. `firestore.rules`, `storage.rules` and `functions/` aren't touched.

## Tests
- Unit: 4 new draft tests and 3 new controller tests.
- Robot journeys (`test/journeys/group_edit_journey_test.dart`):
  - A linked adult adding to their own group without seeing "Add {group}".
  - A linked adult changing answers, private ones included.
  - An organizer changing answers from the group sheet.
  - A linked adult's People and Edit answers at 375 px, 200% text, in dark mode, with 48 px targets.
- `fields_journey_test.dart`: the linked adult's answers now go through Edit answers.

## Checks
- `flutter analyze`, `dart run custom_lint`: no issues.
- `flutter test`: 1702 passed.
- Naming guardrail: green.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
