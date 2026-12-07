# Issue #92: Stage 1.10: Crash reporting

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-16
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/92

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Add crash reporting on iOS, Android and web behind a seam, with no personal data in reports.

## Required context
- Open Question 4: default is Sentry, since it covers web as well as mobile and Crashlytics does not. This item confirms the choice.
- `pubspec.yaml`: exact resolved version as the caret floor, and the existing holds stay.
- New platform calls go behind an interface and provider. `docs/ops/backups-and-alerts.md` tracks status.

## Acceptance criteria
- [x] Crash reporting works on iOS, Android and web.
- [x] Reports contain no personal data, with a test on the scrubbing.
- [x] Tests never reach a real reporter, using the seam.
- [x] One real test crash from dev is confirmed as received.
- [x] The status table in `docs/ops/backups-and-alerts.md` is updated.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenario O-02 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 29
- Requirements: 68
- Technical Decisions: 10
- Scenarios: O-02

## Blocked by
None - ready to start

## Comments

### sookoonspace on 2026-11-16

Crash reporting is on for dev. Verified against the dev Sentry project (sookoon-llc/desk) on iOS, Android and web: reports carry no user, IP, location, device ID or unmasked personal text. PRs #168 and #169; results in docs/ops/backups-and-alerts.md. Turning it on for stg and prod means adding the DSN to .env.stg and .env.prod.
