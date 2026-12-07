# Issue #67: Stage 1.4: Role screens and invite carrying a role

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-08
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/67

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Add the Roles, Role editor and Member detail screens, custom roles, and a role applied when someone joins through the invite.

## Required context
- `member_management_screen.dart`, `functions/src/events/generateInviteCode.ts`, `functions/src/events/joinEvent.ts`, and PR #40 for existing revocation behaviour.
- The link and QR arrive in #79.

## Acceptance criteria
- [x] Screens exist at the `roles` and `roles/:roleId` routes, plus Member detail, each with loading, empty, error and permission-denied states.
- [x] Owners assign built-in roles, edit presets per event, and create custom roles.
- [x] An event has one active invite, which carries a role applied on join.
- [x] An owner can invite someone directly into a role, with no promotion needed after joining.
- [x] Removing someone with permission revokes write access on all paths, and existing behaviour from PR #40 is retained, including rotating the code.
- [x] Leaving warns when it would leave at most one person holding `members.manage`, naming them, so there is always a backup. It never blocks leaving.
- [x] A robot journey shows role assignment changing access live.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenarios H-01, H-07, GE-03, GAP-ANY-33, GAP-CRK-29, GAP-CON-30 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 8, 10
- Requirements: 31, 33 (Roles, Role editor, Member detail), 78a (`roles`, `roles/:roleId`)
- Testing Strategy: 2 (Robot journeys)
- Scenarios: H-01, H-07, GE-03, GAP-ANY-33, GAP-CRK-29, GAP-CON-30
- Interview Ledger: L19

## Blocked by
- #66 Stage 1.4: Cutover to permissions

## Comments

### sookoonspace on 2026-11-08

Done in #121 (backend: invites carry a role, deleteEventRole, shared presets), #122 (Roles, Role editor and Member detail screens, invite role picker, leave warning) and #123 (leave warning follows H-07: warns when at most one member manager would be left, names them, never blocks). H-01, GE-03, GAP-ANY-33, GAP-CRK-29 and GAP-CON-30 are on the finished list. Not deployed to dev yet.
