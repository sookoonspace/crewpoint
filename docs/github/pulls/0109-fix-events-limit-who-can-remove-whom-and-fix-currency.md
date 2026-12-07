# Pull request #109: fix(events): limit who can remove whom, and fix currency

- **State:** merged
- **Opened:** 2026-11-04 by sookoonspace
- **Closed:** 2026-11-04
- **Merged:** 2026-11-04
- **Branch:** `feat/administration-limits`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/109

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Implements #58, part of Stage 1 (#44). Finishes FND-12, and with it all of slice 1.2.

- **Removing:** needs `members.manage`, which owners and admins hold until #66. Only the owner can remove an admin. The UI and server now share the same rule.
- **Owners:** cannot leave without transferring ownership. Transfer arrives in #69, so until then an owner cannot leave.
- **Currency:** rules deny any client change to it.

## Decision worth a look
**Currency is denied outright, rather than checked against expenses.** Rules cannot check whether an event holds money, and no screen changes currency today, so this needs no flag, backfill or race handling. #59's Required context now says that if settings let an organizer change currency, it adds a callable that refuses once money exists.

## Test plan
- [x] `flutter analyze` and `dart run custom_lint`: no issues
- [x] `flutter test`: all passing
- [x] `npm run build` and `npm test`: all passing. The new rule and callable tests failed first
- [x] Gate: FND-01 to FND-10, FND-12, GE-05, H-07 and N-00 are green

**Deploy note:** the rules and `removeEventMember` must be deployed with the app. This PR deploys nothing.

Closes #58

🤖 Generated with [Claude Code](https://claude.com/claude-code)
