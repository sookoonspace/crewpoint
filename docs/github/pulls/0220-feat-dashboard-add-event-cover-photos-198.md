# Pull request #220: feat(dashboard): add event cover photos (#198)

- **State:** merged
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-19
- **Merged:** 2026-11-19
- **Branch:** `feat/event-cover`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/220

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #198 (Spec #186). #198 stays open for the dev CORS check, which needs the owner's go-ahead (below).

## What
- **Event settings → Cover photo** (`event.manage` holders only): choose from the phone or computer, replace, or remove.
  - The photo is picked through `IImageService` at `maxWidth`/`maxHeight` 1600 and quality 85, and stored at `events/{eventId}/cover.jpg`.
  - `EventCoverService` refuses anything other than JPEG, PNG or WebP under 5 MB before uploading. A failed upload changes nothing.
- **Data:** the event document carries `cover: {path, updatedAt}`, and a missing field means no photo. `createEvent` defaults are unchanged.
  - Drift's events table gains `cover_path` and `cover_updated_at` (v17 → v18, `test/database/migration_v17_to_v18_test.dart`).
  - On web, the `kIsWeb` path reads the field straight from Firestore.
- **Showing it:** `coverBytesProvider` reads the device copy for that version (new `ICoverCache` seam: files natively, memory on web) or downloads it through the SDK and keeps it.
  - A replaced photo has a new key, so it's never shown stale.
  - Thumbnails show on an offline cold start once loaded before.
- **Components:** `CpCoverBanner` and `CpCoverThumb` in the design system, with a gallery section. `EventCoverBanner` sits on the Event home (#199 rebuilds that screen) and `EventCoverThumb` on the event list card.
- **No photo:** an accent banner with `eventIcon(event, templateIcons)`.
  - The template's icon comes first. A saved template's event carries its base template's ID.
  - Otherwise `iconForEventType`, now drawn with Lucide tokens, otherwise a plain event icon.
  - Blank, the default for events from before templates, doesn't count as a template icon.
- **Rules:**
  - `storage.rules`: read for anyone with a member document in the event; write and delete only with `event.manage`, checked on the member document; JPEG, PNG or WebP under 5 MB.
  - `firestore.rules`: `cover` may only name this event's own file, plus a timestamp.
- **Deletion:** removing the photo clears the field, then deletes the file. `deleteEventCompletely` (`deleteEvent`, and account deletion) deletes the file too. This step is non-fatal and logged, like account deletion's Storage step.
- **CORS:** Storage CORS is now per flavor (`infra/storage-cors.<flavor>.json`, `scripts/apply-cors.sh`), because dev and stg had no allow-list entry for their own web origins. `docs/ops/storage-cors.md` holds the checklist and record.
- **Docs:** CLAUDE.md's data model and test seams, and `docs/design/design-system.md`.

## Tests
- **Flutter:**
  - Repository mirror and set/clear.
  - Migration.
  - Cover bytes: once per version, stale never shown, offline from the cache.
  - `EventCoverService`: the picker limits, replace, cancel, the size and type limits, a failed upload, remove.
  - Settings widget tests: set, refuse 5 MB, show, replace, remove.
  - The icon fallbacks.
  - The components.
  - All through a fake `IImageService`, with no real Storage.
- **Functions:**
  - `test/events/coverRules.test.ts`, built like `importRules.test.ts`, runs for each of the twelve preset roles. Everyone in the event reads; only Owner, Co-owner and Admin upload, replace and delete; outsiders and signed-out visitors do nothing; 5 MB+ or non-images are refused. It also checks the `cover` field's shape.
  - `deleteEvent` deletes the cover.
  - `roleMatrix.test.ts` is unchanged.
  - Tests now give the Admin SDK a default bucket (`test/env.ts`), as deployed functions have.

## Checks
- `flutter analyze`, `dart run custom_lint`: no issues.
- `flutter test`: 1738 passed.
- Naming guardrail: green.
- `npm run build`: passes.
- `npm test`: 71 suites, 1297 tests passed.

## Open (owner's call)
- Applying the dev CORS allow-list (`scripts/apply-cors.sh dev`) and checking a cover on `crewpoint-dev.web.app`. That changes a real project's bucket, so it waits for approval, as do the rules and functions deploy to dev.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
