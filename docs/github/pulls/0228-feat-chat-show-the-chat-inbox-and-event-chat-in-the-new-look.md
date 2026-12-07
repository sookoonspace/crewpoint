# Pull request #228: feat(chat): show the chat inbox and event chat in the new look (#205)

- **State:** merged
- **Opened:** 2026-11-20 by sookoonspace
- **Closed:** 2026-11-20
- **Merged:** 2026-11-20
- **Branch:** `feat/chat-new-look`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/228

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #205. Part of #186.

## What changed
- **Inbox:** the chats sit in one card. Each row shows the event's cover or icon, its title and the latest message, with the time and unread count on the right. An urgent unread message adds a red Urgent chip with its icon. Loading, error (now with Try again) and empty states use the shared components.
- **Event chat:** the design-system top bar, with back and the urgent-alert button.
  - Your messages are on the right in the accent colour; other people's are on the left with their name.
  - Urgent messages are red and settlements green, each with its icon and label.
  - The composer is a rounded field with a Send button. A failed send shows in red with an icon, and read-only chats show a lock.
  - "Show earlier messages", its retry, the offline note and "start of the chat" keep their keys.
- **Sheets:** the urgent alert and dispute sheets open through `showCpSheet`. Ready-made alerts are radio rows (`chat.urgent.preset.<n>`), and the custom alert is a `CpTextField`.
- **Text:** the English that was hard-coded in chat now comes from `context.strings`: alert presets, Settlement, dispute buttons, snackbars and inbox times.
- **Tokens:** `sizes.bubbleMax` (480, four fifths of the phone column) and radio icons.
- The six chat files leave the guard test's not-yet-migrated list.

## Tests
- `flutter analyze` and `dart run custom_lint` report no issues. The full suite passes (1,765 tests), and so does the naming guardrail.
- Three tests that checked old widget types now check the new ones:
  - the title test now looks at `CpTopBar` instead of `AppBar`, and checks a long title at 320 px instead of a 72 px toolbar;
  - the inbox loading test uses its key instead of the old skeleton;
  - the tile test checks a 48 px tap target instead of a `Card`.
- I rendered the chat, inbox, urgent sheet and dispute sheet to images and checked them in light and dark, and at 320 px with 200% text.

No deploy needed.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
