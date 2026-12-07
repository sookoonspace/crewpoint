# Pull request #272: fix(web): read the browser's time zone instead of falling back to UTC

- **State:** merged
- **Opened:** 2026-11-26 by sookoonspace
- **Closed:** 2026-11-26
- **Merged:** 2026-11-26
- **Branch:** `fix/registration-deadline-zone`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/272

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

- `BrowserDeviceTimezone` (`lib/app/core/services/device_timezone.dart`) reads the browser's IANA zone from `Intl.DateTimeFormat().resolvedOptions().timeZone` (`lib/app/core/web/browser_time_zone*.dart`, web and stub split like `ssr_handoff`), falling back to UTC only if the browser has none.
- `deviceTimezoneProvider` uses it on the web; Android and iOS keep the method channel.
- A journey test checks that a deadline chosen by date is saved as 11:59 PM in the event's zone.

## Why

Found in the #240 checks: the Convention event's deadline, left at its default time, showed "6:59 PM". The settings log shows the first save at 15:18 sent `2027-03-31T23:59Z`. On the web, `MethodChannelDeviceTimezone` has no native handler and returns `UTC`, so events created on the web start in UTC; this one was later set to America/Chicago, and the saved instant then read as 6:59 PM. The conversion itself is right in the VM and in dart2js at `-O2` and `-O4`.

Also affects quiet hours for notifications set up on the web. Events already created on the web keep UTC until an organizer changes their zone in Event settings; the dev test event's deadline needs re-saving.

## Tests

- `device_timezone_test`: the browser's zone is used; none or blank falls back to UTC (failed before).
- New registration journey: deadline by date → 11:59 PM America/Chicago.
- `flutter analyze`: no issues; `flutter test`: 1,818 passed (one unrelated test failed once and passed on rerun); `scripts/build_web.sh dev` builds.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
