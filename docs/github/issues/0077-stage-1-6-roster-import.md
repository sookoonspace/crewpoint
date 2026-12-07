# Issue #77: Stage 1.6: Roster import

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-09
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/77

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Add CSV import with column mapping, a dry-run report and safe re-import, run by a server job that can be left and reopened.

## Required context
- `csv` is already in `pubspec.yaml`. File picking goes through a new seam and provider.
- `storage.rules`, and `functions/src/index.ts` for registering new functions.
- Import stays source-agnostic, since it must serve both a bought tool and native registration in Stage 2 (L6).

## Acceptance criteria
- [x] CSV upload offers column mapping, a dry-run validation report, and row-level errors that do not stop good rows.
- [x] Re-import matches on a mapped external ID, or else on normalised group plus name, and never duplicates.
- [x] Manual edits to unmapped fields are kept.
- [x] The file uploads to a new `events/{id}/imports/` Storage path, readable and writable only with `participants.import`.
- [x] A function parses and validates it, and tracks progress in an `imports/{id}` job document, so the job can be left and reopened.
- [x] The uploaded file is deleted when the job finishes, and after 7 days at the latest.
- [x] File picking goes through a new seam.
- [x] Rows missing from a re-import are listed for review. Confirming marks those groups as cancelled and removes them from counts, keeping the record.
- [x] Long imports show progress, can be left running on the server, and report results when reopened.
- [x] Import needs a connection, and explains this rather than failing silently.
- [x] The `people/import` route exists.
- [x] A robot journey covers import with errors and re-import. Unit tests cover mapping and re-import matching.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] New or changed screens have loading, empty, error and offline states, with retry where an action failed. Forms keep entered data on failure, and leaving a form with unsaved changes asks for confirmation.
- [x] New or changed screens work from 375 px to desktop using `ResponsiveShell`, `ContentMaxWidth` and `Breakpoints`, at 200% text, with semantic labels, 48 px targets and themed colours in light and dark mode.
- [x] Strings go through `context.strings` and the label resolver once it exists. Interactive widgets have `domain.feature.action` keys, and journeys use bounded pumps.
- [x] Tests for scenarios X-01, X-02, X-03, X-06, S-02 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 17
- Requirements: 44, 44a, 45, 75, 78a (`people/import`)
- Testing Strategy: 2 (Unit, Robot journeys)
- Scenarios: X-01, X-02, X-03, X-06, S-02
- Interview Ledger: L6

## Blocked by
- #76 Stage 1.6: Custom fields and categories

## Comments

### sookoonspace on 2026-11-09

Done in #142 (server) and #143 (app).

- **Upload:** the CSV goes to `events/{id}/imports/` in Storage, which needs `participants.import`. `onImportQueued` checks or applies it, writing `report` and `progress` so the job can be left and reopened.
- **Matching:** on external ID, or else on group plus name, normalised, and never duplicates. Only mapped columns are written.
- **Missing groups:** listed for review, and `cancelImportedGroups` marks confirmed ones cancelled, keeping the records.
- **File cleanup:** the file is deleted when done, and `cleanupImports` removes any left after 7 days.
- **Finished:** X-01, X-02, X-03 and X-06 are on the CI list. S-02 (headcounts and the 2,000 tier) finishes with the scale item. Its 108-family import under 2 minutes already passes.
- X-03's "QR revoked" has no QR to revoke yet; cancelled people leave counts now, and per-group QR codes arrive in Stage 2.
