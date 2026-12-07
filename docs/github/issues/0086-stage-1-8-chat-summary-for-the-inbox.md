# Issue #86: Stage 1.8: Chat summary for the inbox

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-11
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/86

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Keep a server-maintained chat summary per event, and use it for inbox previews and unread badges.

## Required context
- `lib/app/features/chat/application/global_inbox_provider.dart`, `lib/app/features/dashboard/application/unread_badge_provider.dart`, `chat_inbox_screen.dart`, and `test/robots/chat_inbox_robot.dart`.

## Acceptance criteria
- [x] Each event keeps a server-maintained chat summary with the latest message and a message count.
- [x] The global inbox uses this, plus `chatReads`, for previews and unread badges, instead of loading every event's messages.
- [x] Urgent-unread status comes from the same summary.
- [x] Previews never show an amount the viewer may not read. If #73 has not landed yet, it covers this path when it does.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- Requirements: 57a

## Blocked by
- #66 Stage 1.4: Cutover to permissions
- #85 Stage 1.8: Chat paging and mirror fixes
