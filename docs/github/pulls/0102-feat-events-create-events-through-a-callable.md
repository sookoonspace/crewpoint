# Pull request #102: feat(events): create events through a callable

- **State:** merged
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-04
- **Merged:** 2026-11-04
- **Branch:** `feat/create-event-callable`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/102

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Implements #51, part of Stage 1 (#44). Finishes FND-03.

- **`createEvent` callable:** the only way to create an event, with the caller as Owner. Membership never comes from the client, so nobody can be listed without their own action. #89 extends it with template data.
- **Rules:** deny all direct client event creation. Adding a stranger through an update was already denied, and now has an acceptance test.
- **Form:** needs a connection. Without one, it keeps what was entered, explains why, and offers retry with the same ID.

## Behaviour change
Creating an event offline used to queue and sync later. It now needs a connection, as Req 63a requires.

## Test plan
- [x] `flutter analyze` and `dart run custom_lint`: no issues
- [x] `flutter test`: all passing, including offline retry on the real form
- [x] `npm run build` and `npm test`: 256 passed
- [x] Gate: FND-01, FND-02, FND-03, GE-05, H-07 and N-00 are green

**Deploy note:** `createEvent` and the new rules must be deployed together with the app. This PR deploys nothing.

Closes #51

🤖 Generated with [Claude Code](https://claude.com/claude-code)
