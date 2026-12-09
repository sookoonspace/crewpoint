# Issue #351: Stage 2B: Age group changes and people already registered

- **State:** closed
- **Opened:** 2026-12-09 by sookoonspace
- **Closed:** 2026-12-09
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/issues/351

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #321

## What to build
When an organizer changes an age group's ages, CrewPoint shows who is already in the event and would move to a different age group. The organizer then chooses whether to keep them where they are or move them, and, when moving them, whether their fees stay the same or follow the new age group. Owner decision, Dec 9, 2026, resolving the age-cutoff gap in C-08.

## Required context
- Age groups are `settings.categories` (`id`, `name`, `minAge`, `maxAge`, `isChild`), edited on the Fields screen (`CategoryEditorSheet`), today written straight by the client (`ParticipantRepository.saveCategories`).
- A person's `categoryId` (and `isChild`) comes from their birth date in `private/details` on the event's first day (`ageOn`, `categoryForAge`); people in an age group without an age rule were picked by hand.
- `onFeePeopleWritten` re-prices a group when a person's `categoryId` changes, and `repriceGroup` prices again any person whose stored fee line has a different category.
- Waivers can apply to one age group (`appliesTo.kind == "category"`); photo consent, counts, exports and People's filters read `categoryId`.

## Acceptance criteria
- [x] A new callable `saveCategories` (`event.manage`) is the only way to change `settings.categories`; rules refuse client changes to it, and the Fields screen saves through `MemberCalls.saveCategories`. Categories are checked: up to 20, each with an ID, a name up to 60 characters, ages 0 to 130 with the minimum not above the maximum (`reason: "invalid"`).
- [x] With `preview: true` it writes nothing and returns who would move: the total, counts by old and new age group, how many people are skipped because there's no birth date, and whether the event has prices.
- [x] A person moves only when they have a birth date, their current age group is one worked out from age (or missing, or deleted), and the new age groups put them somewhere else. People in an age group picked by hand stay. The pure planner is `functions/src/participants/categoryMoves.ts`, run against `functions/test/fixtures/category_move_cases.json`; the app shows the server's preview rather than working it out itself.
- [x] `existing: "keep"` saves the new age groups only; people already in the event keep theirs.
- [x] `existing: "move"` also gives each moved person their new `categoryId` and `isChild`, and works out their missing waivers again.
- [x] With `fees: "keep"`, each moved person's stored fee line takes the new age group but keeps its amount, in the same write, so nothing is re-priced; Finance can still use Apply new prices.
- [x] With `fees: "update"` (needs `money.refund`, else `reason: "feesNeedRefund"`), their fees follow the new age group at each person's own pricing date, through the existing re-pricing. Paid groups may then owe more or show Refund due; nothing is refunded on its own.
- [x] Each save is logged in `settingsLog` (`categoriesChanged`, the choices and how many moved), and each moved group's registration gets a change log entry (`categoryChanged`) without amounts.
- [x] On the Fields screen, saving an age group asks first only when people would move: "N people already registered would move to a different age group" with the moves listed, then Keep them where they are or Move them; when moving in a priced event, a second choice: Keep what each group owes or Update their fees (only offered with `money.refund`). With nobody moving it saves at once. The same applies to deleting an age group.
- [x] Acceptance: C-08 covers both a changed price and a changed age cutoff (moved, fee kept; moved, fee updated) and is marked PASS.
- [x] Widget and robot journey tests for the choices; server tests for the preview, both choices, permissions, waivers and the fee write; the role matrix covers the locked `settings.categories`.
- [x] Quality floor (Req 53): 48 px tap targets, readable at 320 px with 200% text, dark mode, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only; a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the emulators; `flutter analyze`, `dart run custom_lint` and `flutter test` pass; naming guardrail and cspell pass.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval; stg and prod untouched. CLAUDE.md, "What CrewPoint Can Do" and the to-do list are updated.

## Blocked by
- None (#327 is done).

## Comments

### sookoonspace on 2026-12-09

Merged in #352 after green CI and the owner's go-ahead. Not deployed yet: dev deploy waits for the owner's approval (rules first, then functions, then Hosting, together, since the old app's direct write is now refused).
