# Pull request #11: feat(notifications): Phase 6.2 web push + platform-tagged token schema

- **State:** merged
- **Opened:** 2026-06-08 by sookoonspace
- **Closed:** 2026-06-08
- **Merged:** 2026-06-08
- **Branch:** `feat/push-notifications-v1`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/11

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
- Token storage migrates from `string[]` to `{value, platform}[]` on `users/{uid}/private/profile.fcmTokens`. CF reader (`extractTokenValue`) accepts both shapes so pre-migration installs keep receiving pushes; `pruneDeadTokens` now `arrayRemove`s the exact stored entry.
- `FcmService` gains `platform` + `vapidKey` constructor args; default platform derives from `kIsWeb`. `vapidKey` threads through `gateway.getToken({vapidKey})` for web. `fcmServiceProvider` reads `vapidKey` from `--dart-define=FIREBASE_VAPID_KEY`.
- `web/firebase-messaging-sw.js` registers the background handler via `firebase-{app,messaging}-compat 10.13.2`; dev config baked in with a per-flavor swap note for deploy.

## Changes
- `lib/app/core/services/fcm_service.dart`, `fcm_gateway.dart` — platform + vapidKey threading
- `lib/app/core/providers.dart` — `--dart-define=FIREBASE_VAPID_KEY` wiring
- `lib/app/features/profile/data/firestore_user_repository.dart`, `domain/repositories/i_user_repository.dart` — new `{value, platform}` write shape; required `platform` param on `addFcmToken` / `removeFcmToken`
- `functions/src/notifications/sendPush.ts` — `extractTokenValue` back-compat reader + `TokenOwner.rawToken` for shape-preserving prune
- `web/firebase-messaging-sw.js` — new
- Test fakes updated across 4 files for the new repo signature
- `ai_specs/push-notifications-plan.md` — Phase 6.2 marked ✓

## Testing
- [x] `flutter analyze` — 1 pre-existing TableMigration warning
- [x] `flutter test` — 808 pass (+4), 4 skipped
- [x] `npm --prefix functions test` — 157 pass (+3 across `extractTokenValue`)
- [ ] Manual web smoke deferred: `flutter run -d chrome --dart-define=FIREBASE_VAPID_KEY=<vapid>` — verify (a) notification permission prompt, (b) token persisted with `platform: 'web'`, (c) background push fires a system notification, (d) tap routes to the deep-linked page

🤖 Generated with [Claude Code](https://claude.com/claude-code)
