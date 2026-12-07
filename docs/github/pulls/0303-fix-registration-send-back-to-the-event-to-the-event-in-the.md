# Pull request #303: fix(registration): send Back to the event to the event in the app

- **State:** merged
- **Opened:** 2026-12-02 by sookoonspace
- **Closed:** 2026-12-02
- **Merged:** 2026-12-02
- **Branch:** `fix/registration-back-to-event`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/303

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #233 (Req 9). Found on dev: after accepting a waitlist offer, **Back to the event** on My registration opened the public page (`/e/checks-2026`) instead of the event in the app.

- Back to the event, and the top bar's back when there's nothing to pop, now open `/dashboard/event/<id>` when the event is in "My events" (matched by its link name), else the public page. If "My events" hasn't loaded yet (opened straight from a link), it waits up to 3 seconds.
- My registration keeps listening to "My events", since Riverpod 3 pauses a provider nobody listens to.
- `SignInHarness.myEvents` feeds "My events" in tests; a journey covers both cases.

All 1,977 tests pass; analyze and custom_lint are clean.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
