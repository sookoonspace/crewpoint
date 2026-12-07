# Pull request #215: feat(design): add buttons, fields, choices, sheet and dialog (#193)

- **State:** merged
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Merged:** 2026-11-18
- **Branch:** `feat/design-form-components`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/215

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #193 (Spec #186).

## What
- **Buttons:** `CpButton` comes in primary, secondary, text and destructive variants.
  - `busy` shows a spinner, ignores taps and reads as unavailable, so a save can't run twice.
  - `onPressed: null` disables the button.
- **Fields:** each has a label, a red required star (read as "required"), help, and an error with an icon in the help's place. All of them line up the same way.
  - `CpTextField`: works alone or inside a `Form`.
  - `CpSelectField`: for pickers such as the group picker.
  - `CpDateField`: opens the platform's own picker, a wheel on iOS and the calendar dialog elsewhere.
  - `CpSwitchRow`: uses `Switch.adaptive`.
  - `CpField`: gives custom inputs the same frame.
- **Choices:** `CpChoiceChips` handles single and multiple answers, and `CpSegmented` is for Adult/Child or Yes/No.
  - **Haptics:** a selection tick on iOS, Android's own tap feedback on Android (Req 21).
- **Sheet and dialog:** `showCpSheet`, `CpDialog` and `showCpTextPrompt`.
  - **#185 fix:** the prompt owns its text controller and disposes it only when it leaves the tree. A regression test rebuilds the closing dialog while the keyboard goes down.
- **Gallery, goldens and guide:** four new gallery sections, 12 new goldens made on Linux by the Design goldens workflow (the existing 24 unchanged), and sections in `docs/design/design-system.md`.
- **Plain widgets:** the components have no Riverpod or Firebase imports, and the imports test covers the new files.

## Checks
- `flutter analyze`, `dart run custom_lint`: no issues.
- `flutter test`: 1654 passed.
- Naming guardrail: green.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
