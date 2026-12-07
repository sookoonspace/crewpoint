# Pull request #211: docs(design): add the Round 2 mockups in Slate and sage (#190)

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Branch:** `docs/design-round-2-mockups`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/211

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #190 (Spec #186). Stacked on #210; GitHub moves the base to `main` once #210 merges.

## What
- `docs/design/mockups/round-2/`:
  - The nine phone screens (390 px): Home, Event home, People, New group, Person form, Schedule (day), Tasks, Budget and Create event.
  - An Event home without a cover photo.
  - The Event home and People list and detail at 1280 px.
  - Every screen in light and dark, as HTML and PNG.
- The mockups use Slate and sage with Lucide icons (ledger L22) and the Convention template's words.
- `_src/kit.mjs` now holds the tokens, icon names and PNG export for both rounds. Round 1's HTML output is unchanged.
- The private review page (same link as Round 1) now shows Round 2, with Round 1 folded away. A local copy is in `round-2/overview.html`.

## Not included
No mockups for chat, settings, roles, counts or other admin screens (Req 11).

## Open
The owner approves the set (the last criterion on #190).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
