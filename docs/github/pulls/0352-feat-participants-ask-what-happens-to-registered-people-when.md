# Pull request #352: feat(participants): ask what happens to registered people when ages change

- **State:** merged
- **Opened:** 2026-12-09 by sookoonspace
- **Closed:** 2026-12-09
- **Merged:** 2026-12-09
- **Branch:** `feat/351-age-group-changes`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/352

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #351.

The owner decided on Dec 9, 2026 to settle the age-cutoff gap in C-08 with a choice made each time the ages change.

## What it does
- **New `saveCategories` callable** (`event.manage`). It is now the only way to change `settings.categories`, and the rules refuse client changes.
  - It checks the age groups: at most 20, unique IDs, names up to 60 characters, ages 0 to 130, and the minimum no higher than the maximum.
  - `preview: true` writes nothing. It returns who would move (by old and new age group), how many people stay because they have no birth date, and whether the event has prices and the caller holds money.refund.
  - The pure planner `planCategoryMoves` decides who moves, tested against `category_move_cases.json`. People move only when they have a birth date and an age group worked out from age; age groups picked by hand never move anyone.
- **`existing: "move"`** gives each moved person their new age group, child flag and missing waivers, and logs the change in `settingsLog` and on each group's registration.
  - With `fees: "keep"`, each moved person's stored fee line takes the new age group in the same write, with its amount unchanged, so nothing is re-priced.
  - With `fees: "update"` (needs money.refund, else `feesNeedRefund`), the existing re-pricing charges them for the new age group at each person's own pricing date.
- **Fields screen:** saving an age group, the Child and Adult preset, or a delete asks first, but only when someone would move.
  - The question lists the moves, then offers Keep them where they are (the default) or Move them.
  - In a priced event it also offers Keep what each group owes or Update their fees. Without money.refund it explains that fees stay the same.
  - The text is translated into Gujarati.
- **Removed** `ParticipantRepository.saveCategories`, the direct client write that the rules now refuse.

## Tests
- `npm test`: 123 suites, 2156 tests pass.
  - New: `categoryMoves.test.ts` (6 shared cases) and `saveCategories.test.ts` (7).
  - A role matrix row covers the locked age groups.
- `flutter analyze` and `dart run custom_lint` are clean.
- `flutter test`: 2,184 pass.
  - New: 7 journeys in `fields_journey_test.dart`, covering nobody moving, moving with fees following, the default keep, no money.refund, Cancel, a failure, and 320 px at 200% text in dark mode.
- Acceptance: C-08 covers the changed price and the changed age cutoff (fee kept, then fee following), passes, and is now a finished scenario. The report is regenerated.
- cspell and the naming guardrail pass.

## Deploy
Not deployed. The order is rules, then functions, then Hosting, on crewpoint-dev only, with the owner's approval. The rules and the app must go out together, because the old app's direct write is now refused.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
