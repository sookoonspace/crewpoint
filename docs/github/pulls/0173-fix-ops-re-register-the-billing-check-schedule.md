# Pull request #173: fix(ops): re-register the billing check schedule

- **State:** merged
- **Opened:** 2026-11-17 by sookoonspace
- **Closed:** 2026-11-17
- **Merged:** 2026-11-17
- **Branch:** `fix/billing-check-schedule`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/173

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #93. GitHub had not started any scheduled run of `billing-check.yml` in the 7 hours after it was added. Changing the cron line (17 → 43 past the hour) makes GitHub register it again.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
