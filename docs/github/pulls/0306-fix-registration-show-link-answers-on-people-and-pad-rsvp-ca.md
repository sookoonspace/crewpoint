# Pull request #306: fix(registration): show link answers on People and pad RSVP cards

- **State:** merged
- **Opened:** 2026-12-05 by sookoonspace
- **Closed:** 2026-12-06
- **Merged:** 2026-12-06
- **Branch:** `fix/rsvp-answers-on-roster`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/306

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Found while testing personal links on dev in Chrome.

- **People list:** everyone on a personal link showed as "Submitted" with a green tick, even people who answered No or Maybe. Each row now shows the answer (Coming, Not coming, Maybe coming, Not answered) with its own icon and colour, and an extra guest also shows "Guest of …". English and Gujarati.
- **Personal link page:** the cards had no inner padding, so text sat on the card edge. They now use the standard card padding.

Tests: a People journey checks each answer and that no link guest shows "Submitted"; the link page journey checks every card has padding. `flutter test` 2008 passed, analyze and custom_lint clean.

Part of #252

🤖 Generated with [Claude Code](https://claude.com/claude-code)
