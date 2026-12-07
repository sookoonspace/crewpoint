# Issue #93: Stage 1.10: Backend alerts and outside billing check

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-17
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/93

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Add backend error alerts for dev and prod, and a scheduled billing check that runs outside Google Cloud.

## Required context
- `docs/ops/backups-and-alerts.md`, `docs/gcp_budget_settings.md`, and the Nov 2 billing lapse, which took down every function with nobody told.
- Applies to prod directly: Req 39 says the operations work is not affected by the lawyer approval.

## Acceptance criteria
- [x] Backend error alerts exist for dev and prod, ignoring non-callable browser requests such as `GET` on callable URLs, and emailing derodian@gmail.com and admin@sookoon.space.
- [x] A scheduled billing check runs outside Google Cloud, with a read-only service account, and alerts on failure.
- [x] One alert is confirmed as actually reaching both inboxes.
- [x] The list in `docs/ops/backups-and-alerts.md` is updated.
- [x] Manual results for scenarios O-01, O-02 are recorded. A scenario shared with another Work Item is finished when all of its parts are.

## Covers
- User Stories: 29
- Requirements: 69-70
- Testing Strategy: 6
- Scenarios: O-01, O-02
- Interview Ledger: L13

## Blocked by
None - ready to start

## Comments

### sookoonspace on 2026-11-17

Done in #171–#174.

- **Backend error alerts:** dev and prod each have **CrewPoint backend errors**, emailing derodian@gmail.com and admin@sookoon.space at most once an hour. It skips `Invalid request, unable to process.` from browser hits on callables. A test error on dev reached both inboxes on Nov 16.
- **Outside billing check:** `.github/workflows/billing-check.yml` runs hourly (43 past) as the read-only `billing-check` service account, signed in without a key through Workload Identity Federation (main branch only). On failure it emails both inboxes through Gmail. A forced test failure reached both inboxes on Nov 16. The first scheduled run went at 09:43 UTC on Nov 17, after GitHub took about 16 hours to start the schedule.
- O-01 and O-02 are PASS, and O-02 is on the finished list. Results are in `docs/ops/backups-and-alerts.md`.
- Follow-up noted in the doc: a failed `onTaskDueScheduled` scheduler run on prod on Nov 6.
