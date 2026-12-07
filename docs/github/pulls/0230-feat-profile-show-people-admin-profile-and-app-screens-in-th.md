# Pull request #230: feat(profile): show people admin, profile and app screens in the new look (#207)

- **State:** merged
- **Opened:** 2026-11-20 by sookoonspace
- **Closed:** 2026-11-20
- **Merged:** 2026-11-20
- **Branch:** `feat/people-admin-profile-new-look`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/230

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Moves the last screens listed in #207 to the design system (Spec #186). Who can see and change what, exports and the update gate work as before. Every existing test key is unchanged.

- **People admin:** Counts, Fields, Import and Link requests use the admin frame, cards and rows.
  - Freeze, field type, import column and payment pickers open lists in sheets.
  - Link requests show the possible matches as rows to choose from.
- **Profile:** a person card, stat cards, Settings and Payment rows, then Sign Out and Delete Account buttons.
  - Theme, Sign out and Delete account use the shared sheet and dialog.
  - Edit profile follows the Person form, with Save in a bottom bar.
- **Notifications, Privacy and the legal pages:** switch rows and rows in cards.
- **Onboarding, sign-in, the update screen and Dev tools:** follow the theme, including dark mode. The Google and Apple buttons keep their logos through a new `CpButton.leading`.
- **Text:** everything on these screens goes through `context.strings`, with new Privacy, Onboarding and Dev groups.
- **Shared pieces:**
  - `CpSaveBar` is the new shared save bar, and `AdminSaveBar` forwards to it.
  - The group sheet's answers now use `AnswerInput`, with the same `people.answer.*` keys, and the old `FieldAnswerInput` is removed.
- **Guard list:** these files are off the design guard's leftover list. What remains there (core widgets, the router and `main.dart`) is #208.

## Tests
- `flutter analyze`: no issues. `dart run custom_lint`: no issues. The naming guardrail passes.
- `flutter test`: 1,766 passed. Test edits only swap old Material widget types for the new components, or read text through its key.
- Checked as rendered images in light and dark, and at 320 px with 200% text. Two problems at 200% were fixed: the sign-in divider overflowed, and the legal footer's links scaled up twice.

Closes #207

🤖 Generated with [Claude Code](https://claude.com/claude-code)
