# Pull request #159: feat(chat): keep a chat summary per event for the inbox

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/chat-summary-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/159

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Server half of #86 (Stage 1.8: Chat summary for the inbox), Req 57a.

- **`onChatMessageWritten`** keeps `events/{eid}/chatSummary/current`: `count`, `latest` (id, sender, text, time, urgent, kind), and `lastUrgentAt` / `lastUrgentSenderId` / `lastUrgentId`. Creates count and may replace the latest; an update to the latest refreshes it; a delete uncounts and falls back to the newest remaining message, clearing the urgent mark if that message was the urgent one.
- It also sets the sender's `users/{uid}/chatReads/{eid}` to `lastReadAt` = the message time and `readCount` = the new count, so nobody sees their own message as unread. The app's unread count is `count − readCount`.
- **Amounts:** the preview text is copied as written. Settlement notices carry an amount only when `chatShowsAmounts` allows it (#73), so the summary never shows more than the message.
- **Rules:** `chatSummary` is read with `chat.send`, like chat, and written by nobody.
- **Backfill:** `migrateToMembers.ts` builds the summary for events that have messages but none (or an out-of-step one); rerun it before deploying.

Tests: summary logic 5, emulator 3, rules 2, migration 1. `npm run build` and `npm test` pass (1,123).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
