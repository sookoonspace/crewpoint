# Issue #64: Stage 1.4: Minimum app version

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-06
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/64

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Read a minimum version at startup and show an upgrade message below it, so the app and backend can move together at cutover.

## Required context
- `package_info_plus` is already in `pubspec.yaml`. It goes behind a new seam and provider in `lib/app/core/providers.dart`.
- `lib/app/core/router/app_router.dart`: never rebuild or recreate the router.

## Acceptance criteria
- [x] The app reads a public `config/app` document at startup, using `package_info_plus` behind a new seam.
- [x] Rules allow public read of `config/app`, and no client write.
- [x] Below the minimum, it shows a full-screen upgrade message, with a store link on mobile and a reload on web.
- [x] If the document cannot be read, the app continues normally.
- [x] Widget tests cover below-minimum, at-minimum and read-failure, on mobile and web variants.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- Requirements: 34a

## Blocked by
None - ready to start
