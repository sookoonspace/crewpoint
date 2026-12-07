# Pull request #180: test(rules): cover the later restricted paths in the role matrix

- **State:** merged
- **Opened:** 2026-11-17 by sookoonspace
- **Closed:** 2026-11-17
- **Merged:** 2026-11-17
- **Branch:** `test/role-matrix-later-paths`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/180

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #95: "Every role is proven against every restricted path."

`functions/test/roleMatrix.test.ts` was written in #70 and was meant to grow as paths landed, but paths from #77–#86 never joined it. Every preset role is now checked against:

- **schedule:** public sessions, and hidden drafts and changes only with `schedule.edit`
- **counts and freezes:** read with `counts.read`, written only by the server
- **imports:** read and queued with `participants.import`
- **link requests and match keys:** link requests are read with `participants.readPrivate`, and match keys by nobody
- **chat summary:** read with `chat.send`
- **settings log:** read with `event.manage`
- **ownership offer:** read by everyone in the event, written only by the server

That is 302 tests, up from 194. Making drafts or counts readable to every role failed 14 of them, so the new tests catch a widened rule. The full `npm test` run passes (1,265 tests).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
