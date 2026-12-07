# Pull request #160: feat(chat): build the inbox from chat summaries, not messages

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/chat-summary-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/160

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

App half of #86 (Stage 1.8: Chat summary for the inbox), Req 57a. Server half: #159.

- **Inbox:** `globalInboxProvider` reads `chatSummaryProvider(eventId)` (`events/{id}/chatSummary/current`) and `eventChatReadStateProvider` for each event, and no longer subscribes to any event's messages.
- **Unread and urgent** come from `inboxUnread`: `count − readCount` since the viewer last read (never below zero); with no read marker, every message; with an older marker that has only a time, at least one when the latest message is newer and someone else's. Urgent when the last urgent message is newer than the marker and not the viewer's own.
- **Read markers** keep `readCount` (Drift `chat_reads.read_count`, v17, migration test). `EventChatPage` marks the chat read with the summary's count when opened and as new messages arrive while it is open. The server moves a sender's marker past their own message.
- **Amounts:** the preview is the message's own text, so it shows an amount only when the message does (#73).
- Tests now feed the inbox summaries through `test/harness/chat_summaries.dart`. Two tests changed meaning: unread now counts from the read marker's count rather than by inspecting each message.

Tests: summary and unread logic 9, read state 2, inbox provider, inbox screen, journey, migration. `flutter analyze`, `custom_lint` clean; `flutter test` 1,535 pass.

Closes #86

🤖 Generated with [Claude Code](https://claude.com/claude-code)
