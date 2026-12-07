# Issue #75: Stage 1.6: Participants, groups and roster

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-08
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/75

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Add participants who may have no account, including children, groups, and a paged roster that stays usable at 5,000 people.

## Required context
- New feature folder follows `data/domain/application/presentation`. Providers are hand-written in `lib/app/core/providers.dart`, with no `@riverpod`.
- Rosters stay online and paged, and are never fully mirrored (Req 74). `test/harness/dashboard_harness.dart` and `test/robots/` show the journey pattern, with bounded pumps.
- Since #59, the settings screen shows `capacity` against `memberIds.length`, the only count that exists so far. Once participants exist, count them instead, because capacity includes people without accounts (Req 18b).

## Acceptance criteria
- [x] `participants`, `groups` and per-participant `private` documents exist, with rules.
- [x] Participants may have no account.
- [x] Children are created only by someone with `participants.edit` or by a linked adult in their group.
- [x] Participants can be put into groups, so a family, team or foursome is handled together. The word used comes from the label resolver.
- [x] Roster screens page, search and filter by group, category and field, and stay usable at 5,000 people. #76 adds category and field filters.
- [x] Non-permitted members cannot browse the roster.
- [x] The `people` and `people/:participantId` routes exist.
- [x] Roster screens explain they need a connection.
- [x] Member documents carry the person's group IDs, and own-group checks use those IDs.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenarios PA-05, Z-01 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 14-15
- Requirements: 40, 43, 78a (`people`, `people/:participantId`)
- Scenarios: PA-05, Z-01
- Interview Ledger: L7

## Blocked by
- #66 Stage 1.4: Cutover to permissions

## Comments

### sookoonspace on 2026-11-08

Done in #138 (server) and #139 (app).

- **Participants:** `participants/{id}`, plus private details for the birth date. People can have no account.
- **Groups:** written by `saveGroup`, `setGroupAdults` and `deleteGroup`. Linking an adult copies `groupIds` onto their member document and grants `group.editOwn`, which is what the own-group rules check.
- **Children:** added only with `participants.edit`, or by a linked adult in their own group.
- **Roster:** online and paged at 50, with name search and a group filter. Tested at 5,000 people.
- **Screens:** `people` and `people/:participantId`.
- **Capacity:** now counts attendees.
- **#76:** the category and field filters arrive there, as planned.
- **PA-05 and Z-01:** also need #76 and #77, so they stay off the finished list.
