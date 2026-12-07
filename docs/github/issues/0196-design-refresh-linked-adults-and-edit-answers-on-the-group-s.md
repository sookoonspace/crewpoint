# Issue #196: Design refresh: linked adults and Edit answers on the group screen

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/196

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #186

## What to build
A group's linked adult can add people to their own group and change their group's answers, and organizers can change a whole group's answers in one place, through the group screen's edit mode.

## Required context
- Spec #186 Req 26, 37, 39; Technical Decision 4; Testing Strategy 2.
- How a linked adult sees People today: `roster_screen.dart` (`ownGroups` from `myMemberProvider`, no group sheet without `participants.edit`).
- Rules for linked adults: `firestore.rules` (`inMyGroup`, `group.editOwn`, the `fields`/`filterTags` update path).
- The group screen from the New group Work Item.

## Acceptance criteria
- [x] For a linked adult, People shows a "Your {group}" header for each group they are linked to, with "Add people" and "Edit answers".
- [x] A linked adult never sees "Add {group}" and cannot rename the group, change its adults, delete it or change invitations.
- [x] "Edit answers" opens the group screen in edit mode: the group's answers and one filled-in card per existing person, saved in one go with the same retry, offline and double-tap rules as adding.
- [x] Organizers with `participants.edit` get "Edit answers" on the group sheet.
- [x] Private answers show and save only for someone allowed to read private details (a linked adult of the group is).
- [x] Existing rules are unchanged; existing participant and group rules tests keep passing.
- [x] Robot journeys cover: a linked adult adding to their own group and not seeing "Add {group}"; a linked adult changing answers; an organizer changing answers from the group sheet.
- [x] Quality floor (Req 45, 46): tap targets at least 48 px, text at 200% without clipping, dark mode works, status shows icon and colour together, all text through `context.strings`, general concepts through `event.words`, naming guardrail passes.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass, using seams and fakes only; no test initialises Firebase or touches a real project.
- [x] Merges after CI; reaches dev only with the owner's approval for that deploy. Stg and prod wait (Spec Req 3).

## Covers
- User Stories: 6
- Requirements: 26, 37, 39
- Technical Decisions: 4
- Testing Strategy: 2, 3
- Interview Ledger: L5, L11

## Blocked by
#195
