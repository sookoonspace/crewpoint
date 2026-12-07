# Pull request #12: feat(notifications): remove critical-alert entitlement + Option B suppression

- **State:** merged
- **Opened:** 2026-06-08 by sookoonspace
- **Closed:** 2026-06-09
- **Merged:** 2026-06-09
- **Branch:** `feat/remove-critical-alert-entitlement`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/12

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
- Phase 4 V2.1 (Apple `critical-alerts` entitlement + per-recipient `criticalOptIn` opt-in) **withdrawn for V1/V2** — deferring the App Store review risk.
- `chat_urgent` now always emits `interruption-level: 'time-sensitive'` (the Phase 4 fallback path; no entitlement required).
- Suppression policy switches to **Option B**: `chat_urgent` bypasses quiet hours unconditionally but obeys per-event mute. Every other category obeys both.
- Adds `docs/firebase-full-deploy-guide.md` capturing today's dev/stg deploy sequence for future reference.

## Changes
**iOS** — `Runner.entitlements`: remove `com.apple.developer.usernotifications.critical-alerts`.
**Android** — `MainActivity.kt`: drop `isDndAccessGranted` / `requestDndAccess` MethodChannel handlers. `crewpoint_chat_urgent` keeps `setBypassDnd(true)` (no-op without policy grant).
**Server (`functions/`)** — `sendPush.ts`: `buildApnsAps` drops the `criticalOptIn` arg and hard-codes `chat_urgent → 'time-sensitive'`. `TokenOwner` drops `criticalOptIn`. `suppress.ts`: `shouldSuppress` signature loses `criticalOptIn`; chat_urgent now bypasses quiet hours but obeys event mute.
**Dart (`lib/`)** — `NotificationPrefs`: drops `criticalOptIn` field; `fromMap` silently ignores legacy doc values. `NotificationSettingsScreen`: drops the opt-in tile + `_CriticalOptInDndWarning` banner + `_dndAccessGrantedProvider`. `INotificationChannels`: drops `isDndAccessGranted` / `requestDndAccess`.
**Tests** — 8 critical-alert tests removed; 2 suppress.test.ts cases consolidated to Option B; 1 new compat test (`fromMap` silently drops legacy `criticalOptIn`).
**Plan / docs** — Phase 4 marked withdrawn with re-introduction note; Phase 5 suppression bypass description updated to Option B; deploy guide drops the entitlement prereq.

## Testing
- [x] `flutter analyze` — 1 pre-existing TableMigration warning
- [x] `flutter test` — 798 pass, 4 skipped (was 808; -10 from removed tests)
- [x] `npm --prefix functions test` — 155 pass (was 157; -2 from consolidated suppress.test cases)
- [ ] Manual smoke deferred until deploy: confirm chat_urgent push lands with `time-sensitive` priority (lock-screen visible during Focus, won't pierce DND). Tap-to-open + per-event mute action still work.

## Re-introduction path
A V3+ revival is a small additive PR: re-add the entitlement, re-add `criticalOptIn` to `NotificationPrefs` (default false, additive), restore the settings tile + warning banner, switch `buildApnsAps` back to per-recipient mapping. Firestore docs that picked up `criticalOptIn` during V1/V2 are silently ignored today, so no migration is needed when it returns.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
