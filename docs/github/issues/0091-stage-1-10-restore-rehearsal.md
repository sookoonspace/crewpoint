# Issue #91: Stage 1.10: Restore rehearsal

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-12
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/91

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Rehearse a Firestore restore into a new database on dev, and document the result. Manual.

## Required context
- `docs/ops/backups-and-alerts.md` has the commands and the "Still to do" list.
- `crewpoint-dev` holds real data, so restore only into a new database.

## Acceptance criteria
- [x] A backup is restored into a new database on dev, with live data untouched.
- [x] Events and expenses are checked in the restored database, then it is deleted.
- [x] The result is documented in `docs/ops/backups-and-alerts.md`, and its list is updated.
- [x] Manual results for scenario O-03 are recorded. A scenario shared with another Work Item is finished when all of its parts are.

## Covers
- User Stories: 29
- Requirements: 67
- Testing Strategy: 6
- Scenarios: O-03

## Blocked by
None - ready to start
