# Pull request #167: docs(ops): record the dev restore rehearsal and add a restore check

- **State:** merged
- **Opened:** 2026-11-12 by sookoonspace
- **Closed:** 2026-11-12
- **Merged:** 2026-11-12
- **Branch:** `docs/restore-rehearsal`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/167

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #91.

## What happened on crewpoint-dev (Nov 12, 2026)
- Restored the newest daily backup (snapshot 14:22 UTC, the newest of nine kept from Nov 4–12) into a **new** database, `restore-test`. Live `(default)` was only read.
- The restore took 8 min 33 s (18:51:44 → 19:00:17 UTC).
- Compared it with live using the new read-only `functions/scripts/checkRestore.ts`:
  - Counts matched in every collection: 4 events, 3 users, 3 invites, 7 members, 3 expenses, 8 tasks, 15 messages.
  - All 4 events, 3 expenses and 7 members were identical to live.
  - No event in the copy was newer than the backup.
- Deleted `restore-test` at 19:00:45 UTC. Only `(default)` is left.

## Changes
- `docs/ops/backups-and-alerts.md`: how to wait for the restore, check it and delete it; a table of rehearsals; what the rehearsal does not cover; and the updated to-do list (rehearse on prod data, write a script to copy lost data back into `(default)`).
- `functions/scripts/checkRestore.ts`: a read-only check that refuses `(default)` as the copy.
- O-03 is marked PASS as a manual result. It is not in `finished_scenarios.json`, since there is no automated test.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
