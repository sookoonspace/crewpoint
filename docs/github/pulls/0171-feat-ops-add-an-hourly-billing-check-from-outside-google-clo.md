# Pull request #171: feat(ops): add an hourly billing check from outside Google Cloud

- **State:** merged
- **Opened:** 2026-11-16 by sookoonspace
- **Closed:** 2026-11-16
- **Merged:** 2026-11-16
- **Branch:** `feat/billing-check-and-error-alerts`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/171

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #93 (Stage 1.10, Req 69–70).

- `.github/workflows/billing-check.yml`: every hour, signs in to Google Cloud without a stored key (Workload Identity Federation, this repo's main branch only) as the read-only `billing-check` service account, and checks billing is on for dev, stg and prod. On any failure it emails derodian@gmail.com and admin@sookoon.space through Gmail (`ALERT_GMAIL_ADDRESS`, `ALERT_GMAIL_APP_PASSWORD` secrets). `simulate_failure` tests the email.
- `docs/ops/backups-and-alerts.md`: the billing check, and the new **CrewPoint backend errors** alert policies on dev and prod (already created), whose filter skips `Invalid request, unable to process.` from browser hits on callables.

The test results get recorded in a follow-up once both inboxes confirm.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
