# Pull request #298: feat(registration): add the committee's duplicates and merge screens

- **State:** merged
- **Opened:** 2026-11-29 by sookoonspace
- **Closed:** 2026-11-29
- **Merged:** 2026-11-29
- **Branch:** `feat/registration-duplicates-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/298

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #250 (app). The server half was #297.

## What

- **People:** a "Possible duplicates" chip (`registrations.manage` only) lists flagged people. Like the other registration filters, it replaces the others, using one index (`possibleDuplicate`, `sortName`). Compare side by side opens the pairs.
- **Possible duplicates** (`people/duplicates`): each open pair by group names and how many people match, with loading, error and empty states. Also linked from the Registration summary's lists, and from a group's registration ("Possible duplicate of another registration", Compare).
- **Merge screen** (`people/duplicates/:pairId`, Req 39-41):
  - both registrations side by side (stacked on narrow screens and large text): group, status with icon and colour, contact, sent date, and people by name and age band, never birth dates or contact details;
  - **Keep** picks the side, the earlier registration by default;
  - **The same people**: each person on the other side is "Same as" a kept person, or "Moves across as new". It starts from the matcher's pairs, and a kept person can be matched only once (pure `MergeChoice`, unit tested);
  - **Merge** and **Not a duplicate** both ask first, then go back to the list. A registration that changed meanwhile (`wrongStatus`) says so and reloads.
- The change log names merged, merged into, and not a duplicate. A merged-away registration says so.
- `getGroupRegistration` now returns `duplicateOf` and `mergedInto`, with tests.
- Strings are in English and Gujarati (`DuplicatesStrings`). CLAUDE.md is updated. B-11's note is updated, and it stays PARTIAL until 2B payments, for the fee line.

## Tests

- `duplicates_test.dart`: parsing, the default keep side, swapping sides, and marking people.
- `duplicates_journey_test.dart` (9):
  - the committee filters People, compares and merges, with the confirm step and the exact `same` sent;
  - keeping the other side and re-marking people;
  - Not a duplicate;
  - the `wrongStatus` refusal;
  - the links from the group's registration and the summary;
  - access;
  - side by side at 1,200 px;
  - 320 px at 200% text in dark mode, in English and Gujarati.
- `flutter analyze` reports no issues. `dart run custom_lint`, cspell and the naming guardrail pass. `flutter test`: 1,961 passed.
- `npm test`: 1,762 passed, in all 102 suites. The report is regenerated, and only B-11's line changed.

## Still open on #250

B-08 ("Directory opt-in setting per family") is listed on #250 but isn't part of its requirements. It waits for the owner's decision.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
