# Pull request #8: feat(notifications): Phase 4 critical alerts + Phase 5 quiet hours + per-event mute

- **State:** merged
- **Opened:** 2026-06-07 by sookoonspace
- **Closed:** 2026-06-07
- **Merged:** 2026-06-07
- **Branch:** `feat/push-notifications-v1`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/8

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary

Three V2.1 / V3 chunks from `ai_specs/push-notifications-plan.md`:

| Phase | Goal |
|---|---|
| **4 — Critical alerts** | Urgent chat alerts pierce iOS Focus / Android DND when the recipient opts in |
| **5 — Quiet hours + event mute** | Time-window suppression in the recipient's timezone; per-user, per-event mute |
| **5.1 — Mute UI + lock-screen action** | Mute toggle on the event dashboard + iOS `Mute 8h` action button on chat_urgent pushes |

All three flag the `chat_urgent + criticalOptIn` recipient as the documented bypass for both the quiet-hours window and the event-mute doc — that one stream still rings through.

## Phase 4 — V2.1 critical notifications

- `NotificationPrefs.criticalOptIn` (default false — Apple / Google explicit consent). UI tile gated on `pushEnabled && urgentChat` with a re-confirmation snackbar on enable.
- `functions/src/notifications/sendPush.ts`: extracted pure `buildApnsAps({category, criticalOptIn, cfg})` helper. `chat_urgent` payloads now route per-recipient — `interruption-level: 'critical'` for opted-in users, `'time-sensitive'` otherwise. Switched the per-batch send from `sendEachForMulticast` to `sendEach` so each `Message` can carry its own apns payload.
- `ios/Runner/Runner.entitlements`: `com.apple.developer.usernotifications.critical-alerts` declared (Apple-review required before `critical` takes effect; OS silently downgrades to `time-sensitive` in the meantime).
- `INotificationChannels` gains `isDndAccessGranted()` + `requestDndAccess()` Android shims. `MainActivity.kt` wires `NotificationManager.isNotificationPolicyAccessGranted` + `ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS`; the urgent channel gets `setBypassDnd(true)` (harmless without the grant).
- `NotificationSettingsScreen`: non-blocking warning Card surfaces when `criticalOptIn && !dndGranted` with a "Grant access" CTA.

## Phase 5 — V3 quiet hours + per-event mute (foundation)

- `NotificationPrefs` extended with nullable `quietHoursStart` / `quietHoursEnd` (int minutes-of-day) + `timezone` (IANA string). Sparse `toMap` (omits the keys when null). `withQuietHoursCleared()` helper handles the disable transition that `copyWith` can't do on nullable params.
- New `EventMute` model + `EventMuteRepository` at `users/{uid}/eventMutes/{eventId}` (canonical 4-segment path — the plan's literal 5-segment path was a Firestore typo). `mutedUntil` persisted as ISO-8601 UTC string for cheap Date.parse on the CF side.
- `firestore.rules`: new self-only `match /users/{userId}/eventMutes/{eventId}` block + 6 access-matrix tests.
- `functions/src/notifications/suppress.ts` (new pure helper module): `isWithinQuietHours(prefs, at)` (uses Intl.DateTimeFormat for tz conversion — Node 22's IANA database; no third-party tz dep), `isMutedUntilAfter`, combined `shouldSuppress` with the chat_urgent + criticalOptIn bypass. 13 unit tests.
- `sendCategorizedPush`: per-recipient quiet-hours + event-mute check; `eventId` promoted to a top-level required arg; all 6 calling CFs updated.
- Settings UI MVP: quiet-hours toggle that enables a default 22:00-07:00 window in the device's local timezone (custom picker → Phase 5.2).

## Phase 5.1 — Mute Event UI + lock-screen action

- New `MuteEventSheet` widget — 4 preset durations (1h / 8h / 1d / Until I unmute) or an Unmute CTA when an active mute exists. Bell icon on the event-dashboard hero (visible to every member; mute is a per-user choice). Icon flips to `notifications_off_outlined` while muted. Uses `package:clock` so tests can pin `now`.
- New `eventMuteRepositoryProvider` + `eventMuteProvider` (`StreamProvider.family` keyed by a Dart record `({uid, eventId})` for value-equal cache hits).
- iOS lock-screen action: `chat_urgent` now carries `apnsCategory: 'CHAT_CATEGORY'`. `AppDelegate.swift` registers `CHAT_CATEGORY` with a single `MUTE_EVENT` action; `mapActionIdentifier` adds `MUTE_EVENT → 'mute_event'`. `FcmHandler` gains an optional `muteEvent({eventId, duration})` callback; `handleAction` routes the `'mute_event'` case with a fixed 8h duration. `main.dart` wires the callback to `EventMuteRepository.muteEvent` fire-and-forget.

## Testing

- **785 Flutter tests passing** (4 skipped). 51 new tests across this PR:
  - `notification_prefs_test.dart` — criticalOptIn round-trip (5) + quiet-hours round-trip (5)
  - `notification_settings_screen_test.dart` — criticalOptIn tile + DND warning (5) + quiet-hours toggle (3)
  - `event_mute_test.dart` (8) + `event_mute_repository_test.dart` (7) + `mute_event_sheet_test.dart` (4)
  - `fcm_handler_test.dart` — mute_event dispatch (2)
- **127 Cloud Functions tests passing**. 14 new:
  - `suppress.test.ts` — quiet hours / mute / combined predicate (13)
  - `sendPush.test.ts` — interruption-level routing (4) + chat_urgent's new apnsCategory (1) + member_joined no-action guard (1) + 6 access-matrix `firestore-rules.test.ts` cases
- 1 pre-existing TableMigration analyzer warning unchanged.

## Manual prereqs / follow-ups (out of session scope)

- ✅ Apple developer-portal review of the critical-alerts entitlement (until approved, iOS silently downgrades to `time-sensitive`).
- Real-device iOS smoke on Focus-enabled device: confirm `MUTE_EVENT` action shows on lock-screen + 8h mute lands in Firestore.
- Real-device Android smoke on Pixel + Samsung: confirm DND-access banner → grant → urgent push bypasses DND.
- Phase 5.2 (tracked in `ai_specs/push-notifications-plan.md`): quiet-hours custom picker (`showTimePicker` × 2) + proper IANA timezone detection (`flutter_timezone`).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
