# Pull request #143: feat(app): add roster import with mapping, report and re-import

- **State:** merged
- **Opened:** 2026-11-09 by sookoonspace
- **Closed:** 2026-11-09
- **Merged:** 2026-11-09
- **Branch:** `feat/import-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/143

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #77 (app side; the server side was #142).

## What changes
- **Import** (`people/import`, from an Import action on People; needs `participants.import`):
  1. **Choose a file:** a CSV, through the new `IFilePicker` seam, using `file_selector` 1.1.0 (Flutter team; Android, iOS and web).
  2. **Map the columns:** each column shows sample values and a guess (name, group, ID from the other tool, birth date, age, child, category, email or a custom field). Guesses also match the event's own words, so a convention's "Family" column becomes the group without hard-coding a banned word. Each target is used once, and a name column is required.
  3. **Check:** uploads through the new `IImportUploader` seam and queues a check. The report shows ready rows against the total, what will be added, updated and created, and each problem by row and column, such as "Row 3, Diet: missing".
  4. **Import the ready rows:** with a progress bar from the server's `progress`.
  5. **After a re-import:** missing groups are listed, and confirmed ones are marked cancelled through `cancelImportedGroups`. Their records are kept.
- **Leave and reopen:** recent imports are listed, and `?job=` reopens one. The job keeps running on the server.
- **States:**
  - The screen says import needs a connection.
  - A failed upload keeps the file and mapping, ready to retry.
  - An unreadable file is explained.
  - Leaving with a mapped but unchecked file asks first.
- **Finished scenarios:** X-01, X-02, X-03 and X-06 join the list, covered by the backend acceptance tests in #142. S-02 waits for the scale item.

## Tests
- Unit: CSV preview and every column guess, including the event's own word for a group.
- Repository: upload then queue, nothing queued when the upload fails, queueing the apply, reading reports, and recent jobs newest first.
- Journeys, with a fake server answering each job:
  - X-06: errors listed, then the good rows imported.
  - X-02/X-03: a re-import updates people, and a missing family is cancelled.
  - Reopening a job, offline retry keeping the mapping, an unreadable file, no name column, no access, unsaved changes, and 200% text in dark mode.
- `flutter analyze` and `custom_lint` are clean. `flutter test`: 1,295 passed. Acceptance shows the same 6 known gaps.

## Not deployed
Ask before dev. Deploying also needs the Storage rules and the new functions.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
