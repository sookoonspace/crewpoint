# Pull request #158: feat(chat): page chat history and apply only changed messages

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/chat-paging`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/158

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

#85 (Stage 1.8: Chat paging and mirror fixes). App only; no server change.

- **Latest 50 by `docChanges` (Req 57):** `IChatService.latestMessages` listens to `orderBy(timestamp desc).limit(50)` with metadata changes and emits `ChatChanges` (upserts, deletions, the whole window on the first snapshot and the first from the server, and whether it came from the cache). `deletedFromWindow` tells a deletion from a message that only fell out of the window; `staleInCache` clears messages deleted while the app was closed.
- **Mirror:** each change set is applied in one Drift transaction (`ChatMessagesDao.applyChanges`). The device keeps at most 200 messages, trimmed when the mirror starts. The `kIsWeb` fork folds the same changes in memory.
- **Older pages:** `olderMessages` / `ChatRepository.fetchOlder` / `olderMessagesProvider` load 50 at a time from the server, kept in memory. The chat shows "Show earlier messages" above the oldest message, a spinner, a failure with Try again, "This is the start of the chat", or, offline, that earlier messages need a connection.
- **FND-11 (Req 58):** Drift chat messages gain `kind` (v16, migration test), so settlement and dispute bubbles work on mobile; deleted messages leave the mirror.
- `readsFromCache` (added in #82) is folded into `ChatChanges.fromCache`.

**S-07:** the same Mac test (5,000 messages, then one new one) now settles in about **0.1 s with 1 screen update**, down from about 53 s and 4,902 updates.

S-07 and FND-11 are finished and on the CI list. The global inbox still reads each event's latest messages; its server-kept summary is Req 57a.

Tests: window logic, cache/mirror (deletions, kind, stale rows, trimming, sync), older-page controller, chat page (load, start of chat, failure and retry, offline, short chats), migration, acceptance.

Closes #85

🤖 Generated with [Claude Code](https://claude.com/claude-code)
