# Pull request #178: docs: record the live sign-in check and the dev rollout

- **State:** merged
- **Opened:** 2026-11-17 by sookoonspace
- **Closed:** 2026-11-17
- **Merged:** 2026-11-17
- **Branch:** `docs/live-sign-in-results`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/178

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #94 (stays open for the Apple step).

- **L-01 PASS (manual):** Google sign-in worked live on the iOS simulator and the dev website. Linking by verified email worked twice: a new Participant, and the event's owner keeping the Owner role. Signing in again linked nothing new. Both test accounts already existed, so account creation stays covered by unit tests.
- **L-02 NOT RUN:** the Apple ID was locked during a phone outage. The finishing step is written in the scenario.
- `docs/ops/permissions-cutover.md`: log row for today's dev rollout (migration rerun, indexes, 52 functions, rules, Hosting).
- `CONVENTION_TEST_REPORT_v3.md`: only the L-01 and L-02 rows are updated. The full refresh is #95's job.

The throwaway event `signin-check-94` was deleted, and nothing of it remains.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
