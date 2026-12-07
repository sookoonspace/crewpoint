# Pull request #185: fix(participants): keep the group name field alive until its dialog closes

- **State:** merged
- **Opened:** 2026-11-17 by sookoonspace
- **Closed:** 2026-11-17
- **Merged:** 2026-11-17
- **Branch:** `fix/group-name-dialog`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/185

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Naming a new group ("New family" on a convention) crashed the app on the iOS simulator with `A TextEditingController was used after being disposed`, then `_dependents.isEmpty`.

`_askName` disposed the dialog's controller as soon as `showDialog` returned, but the dialog keeps rebuilding during its exit animation, for example as the keyboard closes. The dialog is now a `StatefulWidget` that owns the controller and disposes it when it unmounts.

A new people journey test names a group while the keyboard closes; it failed with the same error before the fix. `flutter analyze`, `custom_lint` and `flutter test` (1,575) pass.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
