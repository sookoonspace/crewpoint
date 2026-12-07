# Pull request #139: feat(app): add the People roster and participant screens

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/participants-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/139

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #75 (app side; the server side was #138).

## What changes
- **People** (`people`), shown on the event hub to anyone with `participants.read` or a linked adult. It uses the event's own word for participants and groups.
  - **Organizers** page through everyone, 50 at a time, and search by the start of a name. They filter by group through a group picker that searches by name, so it works with thousands of groups.
  - **Linked adults** without `participants.read` see only their own groups. Anyone else gets the no-access view.
  - The list is read online only and says so. Load failures explain that it needs a connection, and offer retry. It also has loading and empty states, and pull to refresh.
- **Participant screen** (`people/:participantId`; `new` adds someone, and `?group=` starts in a group):
  - Fields: name, group (with "New group" for organizers), the child switch, and a private birth date.
  - A linked adult can pick only their own groups and can't leave someone without one.
  - The birth date is read only by people who may see it (`participants.readPrivate`, or a linked adult of the group). A crew lead can edit a child without seeing or clearing it.
  - A failed save keeps the form. Leaving with unsaved changes asks first, and removing someone asks for confirmation.
- **Group sheet:** rename, set linked adults, or delete an empty group, through `MemberCalls.saveGroup`, `setGroupAdults` and `deleteGroup`. The fake writes what the server does.
- **Settings:** capacity counts everyone attending, leaving out cancelled people, instead of members with accounts (Req 18b).
- **Your own groups:** `MemberModel.groupIds`, and `myMemberProvider` for your own member document.

## Tests
- Repository: paging, search, group and own-group filters, saving with private details, delete, and count.
- Roster controller: paging, group names, restarting on a new query, and retry after a failure.
- Journeys:
  - paging through 63 people
  - search and group filter
  - Z-01: an organizer adds a child with a birth date; a linked adult sees only their group and adds a child to it; the birth date is shown to the parent but not to a crew lead
  - PA-05: someone with no account
  - no access, and the hub tile
  - offline and retry, a failed save keeping the form, unsaved changes
  - 5,000 people: one page loads and search finds anyone
  - 200% text in dark mode
- Settings: capacity counts attendees.
- `flutter analyze` and `custom_lint` are clean. `flutter test`: 1,240 passed. Acceptance shows the same 6 known gaps.

PA-05 (counts) and Z-01 (age bands and private fields) also need #76 and #77, so they stay off the finished list.

## Not deployed
Ask before dev.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
