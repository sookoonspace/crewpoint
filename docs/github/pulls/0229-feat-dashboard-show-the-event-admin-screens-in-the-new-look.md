# Pull request #229: feat(dashboard): show the event admin screens in the new look (#206)

- **State:** merged
- **Opened:** 2026-11-20 by sookoonspace
- **Closed:** 2026-11-20
- **Merged:** 2026-11-20
- **Branch:** `feat/event-admin-new-look`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/229

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #206. Part of #186.

## What changed
- **Event settings:** cards in the Person form pattern (Event, Venues, Attendance, What this event uses, More, Labels), with Save settings in a bottom bar.
  - Status, currency and attendance policy are select fields that open a sheet. Draft still can't be picked once others have joined, and currency still locks once money is recorded.
  - The time zone picker uses the shared search field and rows.
- **Members:**
  - Roles, Crews and Transfer ownership are link rows at the top, because the top bar holds at most three buttons. Invite is the bar's main "+" button.
  - Everyone else sits in one card with avatars; the Owner has a crown, and the others have an options menu.
  - Rows still load lazily (`DecoratedSliver`), so a large event reads only the names on screen.
- **Member detail:** a person card, then roles as choice chips (or tags when read-only), crews, and a list of what they can do with ticks. Save roles is in a bottom bar, and Remove is a full-width red button.
- **Roles and role editor:** both are cards. Permissions are switches grouped in cards, and Save is in a bottom bar.
- **Crews, transfer and expense access:** design-system rows, dialogs and buttons. Expense access keeps its `RadioGroup` with radio rows in a card.
- **Sheets:**
  - Invite: the role is a select field, and the link and code are in a card. The QR code keeps fixed black-on-white through new `CpFixedColors`.
  - Mute and join use `showCpSheet`.
  - The member picker uses `CpSearchField` and avatar rows.
  - In chosen-people lists, each person now has their own Remove button (`$prefix.$uid.remove`) instead of an untick box.
- **Text:** the English that was hard-coded on members, join and mute now comes from `context.strings`.
- **Tokens:** icons for owner, radio, mute and unmute; sizes `bubbleMax` and `qrCode`.
- **Removed:** `EventDetailScreen`, which nothing used.
- 14 files leave the guard test's not-yet-migrated list. That includes the member picker, chosen people, join and mute sheets, which no other Work Item covers.

Permission gating is unchanged, and every existing key is kept.

## Tests
- `flutter analyze` and `dart run custom_lint` report no issues. The full suite passes (1,765 tests), and so does the naming guardrail.
- Tests that read Material widget types now read the design-system ones: `CpSwitchRow`, `CpSelectField.onTap`, `CpButton`, the draft row in the status sheet, a chip's selected semantics, and `TextField` for fields.
- I rendered members, member detail, roles, the role editor, crews, transfer, expense access, the invite sheet and settings to images. I checked them in light, dark and at 320 px with 200% text.

No deploy needed.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
