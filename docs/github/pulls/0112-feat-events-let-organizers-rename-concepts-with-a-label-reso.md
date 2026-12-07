# Pull request #112: feat(events): let organizers rename concepts with a label resolver

- **State:** merged
- **Opened:** 2026-11-04 by sookoonspace
- **Closed:** 2026-11-05
- **Merged:** 2026-11-05
- **Branch:** `feat/label-resolver`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/112

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Implements #61, and adds GE-01 to the finished list.

## What changed
- **Resolver:** `event.words.one('group')`, `.other('group')` and `.count('group', 3)`, with a matching `resolveLabel` on the backend.
- **One defaults file:** `functions/src/shared/label_defaults.json` holds every term in `GLOSSARY.md`. Functions import it, and the app bundles that same file as an asset and loads it at startup, so there is no copy to drift. It sits inside `functions/src` because deploys only package that folder.
- **Settings:** a collapsed "Words used in this event" section, with singular and plural boxes for each concept. Empty boxes keep the default, and only typed words are stored.
- **Where it's used today:** member wording on the event list and dashboard, the invite sheet, the member screen, the expense PDF heading and the member-joined push.

## Decisions to check
- **Only member wording changes for now:** group, session and most other concepts have no screens yet. #75, #81 and later items use the resolver as they add them.
- **A few member strings stay fixed:** "Member limit" in settings, "Unknown member" for a missing profile, "Demoted to member" and some delete and leave warnings. The first is a technical setting and the others are rare messages, so I left them.
- **Partly filled labels:** with only one form typed, that word is used for both, so "Committee" doesn't turn into a mix like "Committee" and "Members".
- **Task exports:** `Assignee` isn't a glossary term, so task exports don't change.

## Testing
- `flutter analyze` and `custom_lint`: clean.
- `flutter test`: 1,020 passed, 4 skipped.
- `npm run build` and `npm test`: 469 passed.
- Backend acceptance: GE-01 passes, and the only failures are the same 12 planned gaps.
- Resolver tests were written first and seen failing. Screen tests were written alongside the screens.

## Deploy
Not deployed. Only the member-joined push and the rule for `labels` need the backend, so renaming works on screens right away, and #59 and #60 still need deploying first.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
