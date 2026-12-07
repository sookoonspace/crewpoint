# Pull request #227: feat(dashboard): show Create event, Setup and Join in the new look (#204)

- **State:** merged
- **Opened:** 2026-11-20 by sookoonspace
- **Closed:** 2026-11-20
- **Merged:** 2026-11-20
- **Branch:** `feat/create-setup-join`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/227

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #204 (Spec #186).

## What changes
- **Template picker** matches the approved mockup:
  - Close at the top left; your templates first, showing "Based on …".
  - Each template is a card with its icon, description and the "Just a title and a date" tag on the quick ones.
  - Deleting a saved template asks first with a `CpDialog`.
- **Create event** follows the Person form's pattern:
  - Title and date in one card; description and currency in another. The currency picker opens a sheet.
  - Create event sits in a bar at the bottom. Retry and the needs-connection message behave as before.
- **Edit event** follows the same pattern, with Save changes in the bottom bar. Its hard-coded English now comes from `context.strings`.
- **Setup checklist:** finished steps show Done in green with its icon; the rest show a chevron. Skip for now is a full-width button.
- **Join:** the event and role show in a card. Draft, ended, full and already-a-member reasons show beside an icon, and a failed join keeps its own error.
- **Large text:** template cards and setup rows stack, so words don't break mid-way.
- **Guard list:** the five screens are removed from it.
- **Test harness:** the dashboard harness can take a start location and theme mode, as the roles harness does.

## Checks
- `flutter analyze` and `custom_lint` report no issues. The naming guardrail and the full suite (1,765 tests) pass.
- Existing create, edit, join and saved-template tests pass unchanged.
- Rendered and checked: picker, form, edit, setup and join, in light and dark and at 320 px with 200% text.

No deploy needed.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
