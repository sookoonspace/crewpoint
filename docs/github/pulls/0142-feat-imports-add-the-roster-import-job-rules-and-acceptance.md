# Pull request #142: feat(imports): add the roster import job, rules and acceptance tests

- **State:** merged
- **Opened:** 2026-11-09 by sookoonspace
- **Closed:** 2026-11-09
- **Merged:** 2026-11-09
- **Branch:** `feat/import-backend`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/142

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #77 (server side). The import screen follows.

## What changes
- **Pure modules** (`functions/src/imports/`):
  - `csv.ts`: an RFC 4180 reader that handles quotes, commas and line breaks inside cells, a byte-order mark, and Windows line endings.
  - `plan.ts`:
    - Maps columns to name, group, external ID, birth date, age, child, category, email or a custom field.
    - Checks every row. A bad row is listed by row and column and skipped, and the good rows go ahead.
    - Works out the age band on the event's first day.
    - Matches a re-import on external ID, or else on group plus name, normalised, and never duplicates, including within one file.
    - Lists imported groups that have nobody in the new file.
- **The job:** the app creates `events/{id}/imports/{jobId}` (`queued`, `dryRun` or `apply`) and `onImportQueued` runs it on the server, so it can be left and reopened.
  - A check writes a `report`. Applying writes in chunks of 400 with `progress`, then deletes the file.
  - Only mapped columns are written, so an unmapped custom field edited by hand stays.
  - Private answers, birth dates and emails go in the person's private details.
  - The job is claimed in a transaction, so it never runs twice.
- **`cancelImportedGroups`:** confirms the missing groups the job listed. Their people become `cancelled`, leaving counts, and the records are kept (X-03).
- **`cleanupImports`:** runs daily and deletes import files older than 7 days.
- **Rules:**
  - Import jobs need `participants.import`. A client can only create a queued job, or queue a checked one again; the server writes everything else.
  - `imported` on a participant is server-only.
  - Private details may hold an imported `email`.
- **Storage:** `events/{id}/imports/{name}.csv` needs `participants.import`, under 5 MB, with a safe file name.
- **Testing setup:** `npm test` now also starts the Storage emulator (`firebase.json` gains its port), for the Storage rules tests.

## Tests
- Unit: CSV reading, mapping and every row problem, ages and categories, and re-import matching with missing groups.
- Job tests: dry run, apply, unreadable file, re-import keeping manual data, confirming cancellations, and the 7-day rule.
- Rules tests: Firestore and Storage.
- Acceptance:
  - X-01: 400 people with fields and a report.
  - X-02: a re-import adds 24 new people and updates 376, with no duplicates and manual data kept.
  - X-03: a cancelled family is listed, and after confirming 396 people remain.
  - X-06: missing diet, unknown age and a duplicate email are listed, and the good rows import.
  - S-02: 108 families import in under 2 minutes.
- `npm test`: 995 passed. `npm run build` passes.

## Not deployed
Ask before dev.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
