# Pull request #3: feat: events V1 — Firestore-Write/Drift-Read + navigation by ID + lifecycle audit

- **State:** merged
- **Opened:** 2026-05-08 by sookoonspace
- **Closed:** 2026-05-11
- **Merged:** 2026-05-11
- **Branch:** `event`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/3

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary

Two coherent slices of V1 event work, both grounded in the Firestore-Write / Drift-Read architecture:

1. **Create-event flow** (PR #3 original scope) — fixes the silent no-op on the dashboard FAB. New `EventRepository`, three new providers (`eventRepositoryProvider`, `dashboardEventsProvider`, `currentUserIdProvider`), Riverpod-aware `CreateEventScreen`, data-driven `DashboardScreen`. Mirrors `TaskRepository` pattern verbatim — no custom sync engine.

2. **Open-event navigation + lifecycle audit** (added on top, see `event-navigation-fix-and-lifecycle-audit-spec.md`) — fixes the user-reported "Event not found" flash on every event tile tap. Replaces `state.extra` payload passing with resolve-by-ID via the new `EventGuard` widget. Bundles the `_EventActions` `currentUserId` Consumer wrap so Leave/Delete actions work. Appends an Event Lifecycle Deep Dive section to `docs/v1-progress-audit.md`.

## V1 audits shipped

- [`docs/v1-progress-audit.md`](docs/v1-progress-audit.md) — five-pillar matrix with file-cited done/missing claims; recommended deletions; launch-blockers list.
- [`docs/v1-progress-audit.md#event-lifecycle-deep-dive`](docs/v1-progress-audit.md#event-lifecycle-deep-dive) — 12-row matrix walking every step a user can take with an event.

## Key changes

**Foundation:**
- Drop FK on `Events.creatorId` (`text()()`); bump `schemaVersion` 4 → 5; migration via Drift's `TableMigration(events)` table-rebuild.
- Add `createdAt` / `updatedAt` to `EventModel`.
- Add `EventsDao.insertOrReplace` (parity with `TasksDao`).

**Providers (`lib/app/core/providers.dart`):**
- `currentUserIdProvider` — sealed `AuthState` switch.
- `eventRepositoryProvider` — wires `EventsDao` + `firestoreProvider`.
- `dashboardEventsProvider` — `StreamProvider<List<EventModel>>` filtered by uid.
- `eventByIdProvider` — `Provider.family<EventModel?, String>` for resolve-by-ID lookups.

**Repository (`lib/app/features/dashboard/data/event_repository.dart`):**
- Full rewrite. `_firestoreSubs` keyed by uid; `_ensureFirestoreMirror`; `_mirrorSnapshot` (upsert + delete-not-in-set); `disposeMirror`/`dispose`; `createEvent` throws on failure.

**Routing (`lib/app/core/router/app_router.dart`):**
- Six event route builders rewrite from `state.extra as EventModel?` to `EventGuard(eventId: _resolveEventId(state), child: ...)`.
- `_resolveEventId` helper with `RegExp(r'/event/([^/]+)')` fallback against `state.matchedLocation`.
- `MemberManagementScreen` uid threaded via `currentUserIdProvider`.

**`EventGuard` (`lib/app/core/widgets/event_guard.dart` — new):**
- Owns the load / resolved / not-found contract for every event route.
- 750ms cold-start grace timer suppresses the "Event not found" flicker on web reload + multi-device first-load.
- Hardened lifecycle: `didUpdateWidget` resets timer on `eventId` change; `dispose` cancels + nulls timer (contract test guards against "Timer still pending" failures).
- Timer scheduling lives in `ref.listen` + `initState` post-frame eval — NOT in `build`.

**UI (`lib/app/features/dashboard/presentation/`):**
- `CreateEventScreen` is `ConsumerStatefulWidget`; captures `ScaffoldMessenger` before `await`/pop; inline error widget.
- `DashboardScreen` consumes `dashboardEventsProvider` via `AsyncValue.when`; loading/error/empty branches.
- `EventDashboardScreen` — `_EventActions` wrapped in `Consumer(currentUserIdProvider)` so isOwner/isAdmin branches evaluate correctly. Drops `extra:` from quick-link nav.

**Cleanup:**
- Deleted `dashboard_provider.dart`, `i_event_repository.dart`, the obsolete Drift-only repository test.
- `app_router.dart` no longer imports `EventModel`.

## Testing

`flutter analyze`: clean (only the intentional `TableMigration` experimental-API warning).
`flutter test`: **314 passed**, 4 pre-existing skips. Zero "Timer still pending" failures.

New coverage:
- `event_repository_test.dart` — createEvent doc shape, Timestamp serialization, mirror-on-add, mirror-on-delete, disposeMirror idempotency.
- `create_event_screen_test.dart` — happy path against `fake_cloud_firestore`, failure (FailingEventRepo), loading (SlowEventRepo + Completer), defensive sign-out.
- `dashboard_screen_test.dart` — empty/data/loading branches via direct StreamProvider override.
- `dashboard_providers_test.dart` — `currentUserIdProvider` across all `AuthState` cases + `eventByIdProvider` resolution.
- `event_guard_test.dart` (9 tests) — loading, resolved, empty-eventId, in-grace progress, mid-grace re-emission, post-grace fallback, error path, **didUpdateWidget grace reset**, **dispose cancels timer (contract test for the user-flagged failure mode)**.
- `event_actions_uid_wrap_test.dart` — owner Delete vs non-owner Leave under different uid overrides.
- `app_router_test.dart` (parameterized) — six event URLs each resolve to the correct screen; missing-id falls back to `EventNotFoundScreen` after grace; `Back to events` lands on `/dashboard`.
- `create_event_journey_test.dart` (extended) — full robot journey: create event → tile appears → tap tile → land on `EventDashboardScreen`. Closes the user-reported "Event not found" bug end-to-end.

## Manual smoke checklist (verify before merge)

- [ ] iOS sim: create event → tile appears → tap tile → see `EventDashboardScreen` → tap each quick link → return; tap Leave (non-owner) or Delete (owner) → action fires.
- [ ] Web (`flutter run -d chrome --dart-define=FLAVOR=dev`): same flow + reload at `/dashboard/event/{id}/budget` → spinner briefly → resolved screen.
- [ ] Web direct URL `/dashboard/event/{nonexistent}` → spinner for 750ms → `EventNotFoundScreen`.
- [ ] Offline: airplane mode → create event → tile appears immediately → reconnect → confirm doc in Firebase Console.
- [ ] Confirm Firestore doc shape: `creatorId == auth.uid`, `adminIds = [uid]`, `memberIds = [uid]`, `status = 'active'`.

## Follow-ups (audit-flagged, separate PRs before public launch)

- Enable Firestore web offline persistence in `firebase_service.dart` (V1 audit blocker #6).
- Decide Zelle UX: web-banking fallback or scope-cut (V1 audit blocker #7).
- Fix `CreateTaskScreen` + `JoinEventSheet` silent-no-op (same root pattern as the create-event fix).
- Delete dead `SyncEngine` + `i_sync_service.dart` + the stale `profile_test.dart`.
- `event-archive-toggle-spec.md` — make the archive switch persist to Firestore.
- `event-edit-screen-spec.md` — `EditEventScreen` (V1.x).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
