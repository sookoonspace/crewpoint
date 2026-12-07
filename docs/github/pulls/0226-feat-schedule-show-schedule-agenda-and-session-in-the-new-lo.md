# Pull request #226: feat(schedule): show Schedule, Agenda and Session in the new look (#203)

- **State:** merged
- **Opened:** 2026-11-20 by sookoonspace
- **Closed:** 2026-11-20
- **Merged:** 2026-11-20
- **Branch:** `feat/schedule-new-look`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/226

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #203 (Spec #186).

## What changes
- **Schedule** follows the approved mockup: a top bar with back and +, By day / By venue, and a button for each day that jumps to it. The day under way is chosen first.
- **Session rows** (`SessionTile`): the start time beside the title, and the venue with a pin. Tags show Now, who it is for, capacity, Time to be confirmed and Hidden draft. Sessions that are over are muted.
- **By venue:** each venue is a card with its address, directions and Open map, and its sessions below as rows.
- **Agenda:** Now, Next and the days in cards; the person filter uses design-system chips.
- **Session details** for readers: the title card, fact rows and the venue card.
- **Session form** follows the Person form's pattern: cards of fields, pickers that open sheets, and Save in a bar at the bottom. Delete and discard use `CpDialog`.
- **Offline "Last updated" note** uses tokens.
- **Guard list:** the five schedule files are removed from it.

## Checks
- `flutter analyze` and `custom_lint` report no issues. The naming guardrail and the full suite (1,765 tests) pass.
- Existing schedule and agenda journey tests pass unchanged.
- Screens were rendered and checked in light and dark, by venue, the agenda, details, the form, and at 320 px with 200% text.

No deploy needed.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
