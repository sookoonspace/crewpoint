# Pull request #149: feat(app): pick members by paged search and load only names on screen

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/80-member-picker-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/149

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #80 (Req 43a, User Story 25). App half; server half was #148.

**Member picker**
- `MemberPickerSheet` pages through `events/{id}/profiles` (`inEvent == true`, ordered by `sortName`, 30 a page) and searches by name prefix. It handles loading, empty, failure with retry, and the event's own word for "member".
- Uses: the task assignee (`AssigneePicker` field, clear button, "(no longer in event)" kept), who shares an expense, transfer ownership. `ChosenPeopleList` (chosen people + "Choose people") replaces the every-member checklists in crews, group adults and expense access.

**Names only for people on screen**
- `usersByIdProvider` (every profile in the event) is gone. `peopleByIdProvider(PeopleKey(eventId, uids))` reads only the uids a screen shows, one `eventProfileProvider` each. Chat reads senders, tasks read assignees, the inbox reads the latest sender, the ledger reads payers and the people you owe. The members list reads each row's name in the row.
- `IUserRepository.watchEventProfiles` is replaced by `watchEventProfile` and `fetchMemberPage`. Pay links read only the payee.

**Counts and large events**
- `EventModel.memberCount` (server count, falls back to the array), mirrored in Drift schema v13 with a migration test. Used by event tiles, the dashboard, settings and the members title.
- `large_event.dart`: past 50 members a new equal split must name who shares it ("Split with everyone" is still there, but has to be chosen). Editing starts from the expense's own split.
- The budget page shows you plus the 20 largest balances and transfers past 50 members, and reads only those names. PDF/CSV exports read the rest when run.
- Leaving the expense form with changes asks first.

**Tests**
- Flutter: all pass (1,370+); analyze and custom_lint clean.
- Acceptance: the same 6 known gaps.
- New tests: the picker, assignee field, split rules, large-event rules, 1,000-member budget screen, repository paging and the v13 migration.

Before this reaches dev, rerun `migrateToMembers.ts --write` (fills `sortName`/`inEvent` on existing profiles) and deploy the new `profiles (inEvent, sortName)` index.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
