# Pull request #9: feat(profile): Phase 5.2 — quiet-hours custom picker + IANA tz detection

- **State:** merged
- **Opened:** 2026-06-07 by sookoonspace
- **Closed:** 2026-06-07
- **Merged:** 2026-06-07
- **Branch:** `feat/push-notifications-v1`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/9

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary

Phase 5.2 completes the quiet-hours UX: customizable start/end window persisted with the device's true IANA timezone (was: default 22:00-07:00 only, with unreliable iOS tz string).

## Changes

- **New `IDeviceTimezone` service seam** (`lib/app/core/services/device_timezone.dart`):
  - `MethodChannelDeviceTimezone` — production, routes through a dedicated `crewpoint/device_info` channel; returns `'UTC'` on platform failures (web / unknown method).
  - `LocalNameDeviceTimezone` — fallback wrapping `DateTime.now().timeZoneName` for non-Flutter contexts.
- **Native handlers**:
  - `MainActivity.kt` → `TimeZone.getDefault().id`
  - `AppDelegate.swift` → `TimeZone.current.identifier` (proper IANA, not the abbreviation Dart surfaces)
- **`deviceTimezoneProvider`** in `providers.dart`; overrideable in tests.
- **Picker UI**: when quiet hours are enabled, two `ListTile` rows render below the toggle ("Start" / "End"). Trailing `HH:MM` reads from `prefs`. Tap opens `showTimePicker`; selected `TimeOfDay` round-trips to minute-of-day via `setQuietHours`. Rows are absent when the toggle is OFF.
- **`_QuietHoursTile`**: reads IANA tz from `deviceTimezoneProvider` when enabling quiet hours (was the direct `DateTime.now().timeZoneName` call).

## Testing

- **791 Flutter tests passing** (+6 net new):
  - 4 new `device_timezone_test.dart` — LocalName fallback + MethodChannel happy / throws / empty-fallback paths
  - 2 new picker-row tests — rows render with persisted times when enabled, absent when OFF
  - 1 updated tz-from-provider assertion — `_FakeDeviceTimezone('Australia/Sydney')` proves the wiring
- 1 pre-existing TableMigration analyzer warning unchanged.

## Out-of-session follow-ups

- Robot test for the full tz-aware quiet-hours suppression journey (deferred — depends on robot harness in `todo.md:40`; `suppress.ts` pure-helper tests already pin tz-aware enforcement).
- Manual device QA for the `showTimePicker` dialog (Material's input-mode keyboard is brittle in widget tests).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
