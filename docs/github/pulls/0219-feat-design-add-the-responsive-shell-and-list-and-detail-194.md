# Pull request #219: feat(design): add the responsive shell and list and detail (#194)

- **State:** merged
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Merged:** 2026-11-18
- **Branch:** `feat/responsive-shell`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/219

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #194 (Spec #186).

## What
- **`CpShell`** (`lib/app/core/design/layout/`) replaces `ResponsiveShell`, built only from tokens and components.
  - **Under 840 px:** one column with a bottom bar. Each item has an accent pill when selected and a count badge, with 99+ for a hundred or more.
  - **600–839 px:** the column is capped at phone width and centred.
  - **From 840 px:** a left sidebar with the CrewPoint logo (new `CpLogo`, drawn from the colour tokens), the five destinations and sign out.
  - **Keys:** `shell.bar.*`, `shell.rail.*` and the badge keys keep their names.
  - **Resizing:** the body keeps its element across the breakpoint.
- **`CpListDetail`:**
  - **From 840 px:** tapping a row opens it in a right-hand panel. With nothing selected, the panel shows `nav.selectToSee(...)`, for example "Select a participant to see details".
  - **Below 840 px:** the detail is a full page.
  - **Routes:** the route is the source of truth. A detail route builds the list with that row selected through `cpListDetailPage`, so back and shared links work.
  - **Wide pages:** rows change with no transition and share one page key, so the list keeps its scroll position. A small `PageRoute` reads the page's current child, so the panel updates in place.
  - **Resizing:** narrowing makes the open detail a full page, and widening brings back the split.
  - **Unsaved edits:** `CpUnsavedChanges` makes switching rows ask first, using a `CpDialog`.
- **Strings:** `nav.appName` and `nav.selectToSee(thing)` (with "a" or "an").
- **Docs:** a Layout section in `docs/design/design-system.md`, and the CLAUDE.md UI conventions updated.
- **Follow-ups:** People, Tasks and Budget adopt the list and detail in #200, #201 and #202.

## Tests
- `test/design/layout/cp_shell_test.dart`:
  - The bar at 375 px.
  - Capped and centred at 744 px.
  - The sidebar at 1280 px.
  - The body surviving a resize.
  - Badges and their labels.
  - 48 px targets at 200% text in dark mode.
- `test/design/layout/cp_list_detail_test.dart`, through a real `GoRouter`:
  - The prompt, panel selection, a shared link with the row selected, back, the list keeping its scroll position, and the unsaved-edit prompt (keep and discard) at 1280 px.
  - The list alone and full-page details at 375 and 744 px.
  - Narrowing and widening.
  - 200% text in dark mode at all three widths.
- `web_shell_journey_test` now checks the new bar and sidebar by key and selected state. `responsive_shell_test` was replaced by the shell tests above.

## Checks
- `flutter analyze`, `dart run custom_lint`: no issues.
- `flutter test`: 1713 passed.
- Naming guardrail: green.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
