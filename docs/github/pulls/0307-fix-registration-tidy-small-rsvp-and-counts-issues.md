# Pull request #307: fix(registration): tidy small RSVP and Counts issues

- **State:** merged
- **Opened:** 2026-12-06 by sookoonspace
- **Closed:** 2026-12-06
- **Merged:** 2026-12-06
- **Branch:** `fix/rsvp-small-issues`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/307

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Small issues from the Chrome test of personal RSVP links.

- **Counts:** one group reads "1 guest party", not "1 guest parties".
- **Link sheet:** "this guest party's guests" uses the event's word, not "group" (English and Gujarati).
- **Dialogs:** `CpDialog` stops at 480 px (`cp.sizes.dialogMax`), so the Replace link question no longer stretches across a laptop.
- **Extra-guests picker:** numbers show a tick on the chosen one, no arrows.
- **RSVP page:** changing a guest from Yes to No or Maybe asks "Remove Anil's guests?" before removing their extra guests (Keep answer / Remove guests).
- **Publish and invite:** not a bug. A new journey test shows it publishes with the setup screen open; in the browser the note had gone after its 6 seconds.

Tests: flutter analyze, custom_lint, cspell and the full `flutter test` pass locally.

Part of #252

🤖 Generated with [Claude Code](https://claude.com/claude-code)
