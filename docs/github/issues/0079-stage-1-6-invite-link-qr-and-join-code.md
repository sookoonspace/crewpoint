# Issue #79: Stage 1.6: Invite link, QR and /join/:code

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-11
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/79

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Add one shareable, role-carrying link and QR code per event, with an organizer-set expiry, and a web join flow.

## Required context
- `functions/src/events/generateInviteCode.ts`, `lib/app/core/router/app_router.dart` (router is built once and uses `refreshListenable`), and `ai_specs/invite-share-spec.md`.
- QR rendering gets a new interface and provider. New dependencies use the exact resolved version as the caret floor.
- Stage 1 has one active invite per event, so a convention cannot send individual invites until Stage 2. Per-group, single-use and personal links, and opening links directly in the app, wait for Stage 2.
- Since #60, new events start as `draft` (L23), and `generateInviteCode` and `joinEvent` refuse unless the event is published or live. The invite link and `/join/:code` must do the same, and explain it to the person joining.

## Acceptance criteria
- [x] There is one shareable link and QR code per event, carrying a role, with an expiry the organizer sets.
- [x] Rotating replaces the old link.
- [x] On web, `/join/:code` opens the join flow, and signed-out users return there after signing in.
- [x] On a phone, a scanned QR opens this web flow. (The QR encodes the https link; checking it on a real phone needs the web app deployed to dev.)
- [x] The default expiry stays 24 hours on Blank and Party, and lasts until the event starts on other templates.
- [x] An expiry can last a whole registration period.
- [x] Joining explains that it needs a connection when offline.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenario GAP-CON-01 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 19
- Requirements: 47, 56, 78a (`/join/:code`)
- Technical Decisions: 10
- Scenarios: GAP-CON-01
- Interview Ledger: L19

## Blocked by
- #67 Stage 1.4: Role screens and invite carrying a role
