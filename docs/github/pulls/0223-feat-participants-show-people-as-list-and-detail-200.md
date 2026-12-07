# Pull request #223: feat(participants): show People as list and detail (#200)

- **State:** merged
- **Opened:** 2026-11-19 by sookoonspace
- **Closed:** 2026-11-19
- **Merged:** 2026-11-19
- **Branch:** `feat/people-list-detail`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/223

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #200 (Spec #186).

## What changed
- **List and detail from 840 px.** `people/:participantId` shows the roster with that person beside it.
  - With nobody chosen, the panel shows "Select a participant to see details".
  - Narrowing the window turns the panel into a full page. On a phone it's a page of its own, as before.
  - Choosing another person with unsaved edits asks first (Keep editing or Discard).
  - The route builder is `participantPage` in `app_router.dart`. The test harness now uses it too, so tests route the same way as the app.
- **The roster in the new look:**
  - A search field, and filter pills for All, group, category and answer.
  - The "Your {group}" card, and the link-requests row.
  - People in a card with initials and "group · Child · age band", then "Show more" and the online note.
  - "+" moves from a floating button into the top bar, so it never covers the detail panel.
- **Filters survive choosing someone.** Search, filters and scroll position live in `rosterFiltersProvider`. The roster also no longer reloads when it's built again with the same query.
- **Group picker and group sheet** use Cp components. The sheet's delete button said "Delete role" (it borrowed the Roles string); it now says "Delete group" through `event.words`.
- **New components:** `CpSearchField` and `CpFilterChip`, with a "Search and filters" gallery section. Only its three new goldens were added; every existing golden is unchanged.
- `roster_screen.dart` and `group_sheets.dart` leave the guard list.

## Differences from the mockups
- **Detail panel:** the laptop mockup shows a read-only summary with an Edit button. The panel holds the person form from #197 instead, since this Work Item only adds the list and detail layout.
- **Child label:** "Child" moved from a trailing tag into the subtitle, as in the mockup. At 200% text the tag squeezed names onto three lines. The one test that looked for the tag's key now checks the subtitle.
- **Group count:** the list header shows the total number of people when no filter is on. The mockup's group count isn't shown, because no query gives it cheaply.

## Tests
- `test/journeys/people_list_detail_journey_test.dart` covers:
  - the prompt in the empty panel
  - a shared link opening the list with that person selected
  - switching people
  - asking before switching with unsaved edits
  - the search surviving a choice
  - a phone showing the full page
  - resizing to narrow
- `flutter analyze`, `custom_lint`, `flutter test` (1,746 passed) and the naming guardrail all pass.
- I checked phone and laptop in light and dark, plus 200% text on a 320 px phone, using throwaway renders that are not committed.

`link_requests_screen.dart` (the request list itself) is left for #207. No deploy is needed.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
