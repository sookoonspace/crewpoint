# Pull request #212: docs(design): add the Round 2 mockups in Slate and sage (#190)

- **State:** merged
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Merged:** 2026-11-18
- **Branch:** `docs/design-round-2-mockups`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/212

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #190 (Spec #186). Replaces #211, which closed when its base branch (#210) was deleted on merge.

## What
- `docs/design/mockups/round-2/`:
  - The nine phone screens (390 px): Home, Event home, People, New group, Person form, Schedule (day), Tasks, Budget and Create event.
  - An Event home without a cover photo.
  - The Event home and People list and detail at 1280 px.
  - Every screen in light and dark, as HTML and PNG.
- The mockups use Slate and sage with Lucide icons (ledger L22) and the Convention template's words.
- `_src/kit.mjs` now holds the tokens, icon names and PNG export for both rounds. Round 1's HTML output is unchanged.
- The private review page now shows Round 2, with Round 1 folded away. A local copy is in `round-2/overview.html`.
- The owner approved the set on 2026-11-18. The README records the approval, and `ai_specs/design-refresh-work-items.md` has #189 and #190 ticked.

## Not included
No mockups for chat, settings, roles, counts or other admin screens (Req 11).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
