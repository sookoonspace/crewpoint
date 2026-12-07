# Pull request #122: feat(app): add the Roles, Role editor and Member detail screens

- **State:** merged
- **Opened:** 2026-11-07 by sookoonspace
- **Closed:** 2026-11-07
- **Merged:** 2026-11-07
- **Branch:** `feat/role-screens`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/122

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #67 (Stage 1.4 role screens), part 2 of 2: the app. The backend went in with #121.

## What
- **Roles** (`roles`): the presets, edited or not, then custom roles. Each shows how many permissions it has and how many people hold it. You need `members.manage` or `roles.manage` to open it, and only `roles.manage` can change anything.
- **Role editor** (`roles/:roleId`, `roles/new`):
  - Name and permissions, grouped by area.
  - An edited preset can be reset, and a custom role nobody holds can be deleted.
  - The Owner role is read-only.
- **Member detail** (`members/:uid`):
  - Roles as chips, with a live preview of what they allow.
  - Saving and removal.
  - Anyone can see their own page; seeing someone else's needs `members.manage` or `roles.manage`.
- **Members list:** tiles open Member detail, a Roles button appears for those allowed, and custom role names show.
- **Invite sheet:**
  - People with `roles.manage` pick the role the code carries. Changing it makes a new code.
  - "Generate New Code" now really rotates the code. Before, it returned the same one.
  - Calls go through the new `MemberCalls` seam.
- **Leave warning (H-07):** the only person who can manage members is warned before leaving.
- **Dashboard invite tile:** now checks `members.manage`, matching the server. It used to check `event.manage`.
- **Presets:** the app loads `functions/src/shared/role_presets.json` at startup, so the screens show exactly what the server grants.
- **Bug found and fixed:** the role editor first used a lazy list. On a phone, the name field was then not checked when you scrolled down to Save.
- **Screen states:** every screen has loading, error with retry, no access and not-found states. Forms keep what you entered when a save fails, and ask before you leave with unsaved changes.

## Acceptance
H-01, GE-03, GAP-ANY-33, GAP-CRK-29 and GAP-CON-30 are added to the finished list. The gate passes locally with 23 finished scenarios.

## Tests
- Robot journey `test/journeys/roles_journey_test.dart`:
  - Assigning a role.
  - Access changing live while a screen is open.
  - Making a custom role and giving it to someone.
  - Editing a preset and resetting it.
  - Phone and desktop widths.
- State tests in `role_screens_test.dart`, including 200% text.
- `flutter analyze` and `custom_lint` are clean, and `flutter test` passes 1,122.

## Open question
Req 31 says "an event with one remaining `members.manage` holder warns before that person leaves". The Owner always holds `members.manage` and can't leave, so read literally the warning almost never shows. This PR builds the literal version. If the intent was H-07's "at least 2 admins", the warning should show when leaving would leave only one holder. That is a one-line change.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
