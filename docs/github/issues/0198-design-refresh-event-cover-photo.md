# Issue #198: Design refresh: event cover photo

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-19
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/198

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #186

## What to build
An optional cover photo per event, set from Event settings, shown as a banner on the Event home and a thumbnail on the event list card, with a calm fallback banner when there is none.

## Required context
- Spec #186 Req 41–44; Technical Decision 7; Testing Strategy 4, 7.
- Image seam: `lib/app/core/services/image_service.dart` (`IImageService`, picker defaults 512 px), `firebase_image_service.dart`.
- `storage.rules`; Storage rules test model: `functions/test/imports/importRules.test.ts`.
- Event model and Drift: `lib/app/core/database/app_database.dart` (schema v17, migrations), events DAO, `EventRepository`.
- `deleteEvent` in `functions/src/`; `createEvent` defaults.
- Template icons: `assets/templates/*.json` (`icon`), `TemplatePickerScreen.iconFor`, `iconForEventType` (`dashboard/domain/event_type_emoji.dart`); saved templates carry `baseTemplateId`.
- `docs/ops/` for the CORS checklist step.

## Acceptance criteria
- [x] Event settings has "Cover photo" for `event.manage` holders: choose from the phone or computer, replace, or remove.
- [x] The photo is picked with `maxWidth`/`maxHeight` 1600 and quality 85 through `IImageService`, and stored at `events/{eventId}/cover.jpg`.
- [x] The event document carries `cover: {path, updatedAt}`; the app works out the download URL; a replaced photo shows everywhere without a stale copy. A missing field means no photo; `createEvent` defaults are unchanged.
- [x] `storage.rules`: read for anyone with a member document in the event; write and delete with `event.manage` (checked on the member document, not `memberIds`); JPEG, PNG or WebP only, under 5 MB.
- [x] Removing the photo deletes the file; `deleteEvent` deletes `events/{eventId}/cover.jpg`.
- [x] Drift's events table gains `cover_path` and `cover_updated_at` (schema v17 → v18) with `test/database/migration_v17_to_v18_test.dart`; thumbnails show on an offline cold start once loaded before. The `kIsWeb` fork reads the field from Firestore.
- [x] A banner component shows the photo on the Event home and a thumbnail on the event list card.
- [x] With no photo: a calm accent-coloured banner with the event's icon: the template's icon (a saved template uses its base template's), else `iconForEventType`, else a plain event icon. No stock photos, no per-template default photos.
- [x] A Storage rules test built like `importRules.test.ts` runs for each of the twelve preset roles: everyone in the event reads; only `event.manage` holders upload, replace and delete; outsiders and signed-out users do nothing; a file of 5 MB or more, or a non-image, is refused. `roleMatrix.test.ts` is unchanged.
- [x] App tests use a fake `IImageService` and cover set, replace, remove and the banner icon fallbacks.
- [x] `docs/ops/` records the one-time Storage CORS setting for dev, stg and prod, and it is checked on dev.
- [x] CLAUDE.md's data model notes the `cover` field and the Storage path.
- [x] Quality floor (Req 45, 46): tap targets at least 48 px, text at 200% without clipping, dark mode works, status shows icon and colour together, all text through `context.strings`, general concepts through `event.words`, naming guardrail passes.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass, `npm run build` and `npm test` pass, using seams and fakes only; no test initialises Firebase or touches a real project.
- [x] Merges after CI; reaches dev only with the owner's approval for that deploy. Stg and prod wait (Spec Req 3).

## Covers
- User Stories: 8
- Requirements: 41, 42, 43, 44
- Technical Decisions: 7
- Testing Strategy: 4, 7, 9
- Interview Ledger: L7, L12, L13, L21

## Blocked by
#192

## Comments

### sookoonspace on 2026-11-19

Dev Storage CORS applied on 2026-11-18, with the owner's approval. `gsutil cors get gs://crewpoint-dev.firebasestorage.app` shows `infra/storage-cors.dev.json`: `GET` and `HEAD` from `https://crewpoint-dev.web.app` and `https://crewpoint-dev.firebaseapp.com`. A preflight from the dev web origin is allowed, and one from another origin is not. The in-app cover check waits for the #198 rules and functions to be deployed to dev. Recorded in `docs/ops/storage-cors.md` (#221).

### sookoonspace on 2026-11-19

Checked on crewpoint-dev on 2026-11-19, after the owner approved deploying the functions (all 52, from 167c251) and the Firestore and Storage rules.

In the iOS dev app (iPhone 16e simulator), on an event the owner manages:
- **Add:** the photo heads the Event home and shows as the list thumbnail. `events/{id}/cover.jpg` (38 KB) is in Storage, and `cover {path, updatedAt}` is on the event.
- **Replace:** the new file (27 KB) overwrote the old one, and the list thumbnail updated with no stale copy.
- **Remove:** the file and the field are both gone, and the no-photo banner is back.
- A signed-out read of a cover returns 403.

The dev Storage CORS was applied and its preflight checked on 2026-11-18 (`docs/ops/storage-cors.md`). Stg and prod are untouched.
