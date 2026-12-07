# Pull request #266: fix(design): let every message be closed and clear Draft created

- **State:** merged
- **Opened:** 2026-11-25 by sookoonspace
- **Closed:** 2026-11-25
- **Merged:** 2026-11-25
- **Branch:** `fix/snackbar-dismiss`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/266

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

- `CpTheme`: every snack bar shows a close button (`showCloseIcon`, `closeIconColor: surface`), in light and dark.
- `CreateEventScreen`: the "Draft created. Only organizers can see it." message with **Publish and invite** now leaves after its 6 seconds (`persist: false`). The event dashboard's Publish card is the other way to publish.

## Why

Found during the #240/#241 checks on dev web: after creating a Convention event, the message sat over the Setup screen's bottom button with no way to close it except dragging it off. Since Flutter 3.35, a `SnackBar` with an action defaults to `persist: true` and ignores its `duration`. Three messages have actions; the two error messages with Retry (counts export, settle-up) keep staying until handled, and can now be closed.

## Tests

- `create_event_screen_test`: the Draft created message is gone 7 seconds after creating (failed before the fix).
- `cp_theme_test`: a message with an action can be closed with its close button, light and dark (failed before the fix).
- `flutter analyze`: no issues; `flutter test`: 1,811 passed. No design golden shows a snack bar.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
