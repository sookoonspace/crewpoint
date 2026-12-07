# Pull request #41: Docs: record backup and alert setup, fix uptime command

- **State:** merged
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-03
- **Merged:** 2026-11-03
- **Branch:** `docs/ops-backups-alerts-status`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/41

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Updates `docs/ops/backups-and-alerts.md` now that the setup has been applied. It was written as a proposal and had two wrong commands.

## Changes
- Records what is on per project: backups, point-in-time recovery, uptime alerts and budgets.
- **Uptime command fixed:** it now sends a JSON body. A POST with no body gets a 400, which would have raised false alarms.
- **Budget command fixed:** it now includes `--billing-project`. Without it the error wrongly reads like a permissions problem.
- Lists what is still open: restore rehearsal, outside billing check, confirming alert delivery, crash reporting and error alerts.

## Test plan
- [x] Ran the uptime and budget commands against live projects. The dev uptime check passed all 41 results read
- [x] Read back backup schedules and recovery status on each project

🤖 Generated with [Claude Code](https://claude.com/claude-code)
