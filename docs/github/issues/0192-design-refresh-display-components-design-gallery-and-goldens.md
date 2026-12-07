# Issue #192: Design refresh: display components, Design gallery and goldens in CI

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/192

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #186

## What to build
The first set of design-system components, a dev-only Design gallery showing them in light, dark and 200% text, golden tests of the gallery that CI runs, and the first version of the design-system guide.

## Required context
- Spec #186 Req 13 (components), 17, 18; Technical Decision 2; Testing Strategy 5.
- Widgets these replace later: `lib/app/core/widgets/` (`status_badge`, `progress_ring`, `section_label`, `screen_header`, `empty_state_placeholder`, `skeletons`, `loading_animation`, `stat_triplet`, `settings_row`).
- Dev tools route: `AppRoutes.devTools` (`/profile/dev-tools`, `AppFlavor.dev` only) in `lib/app/core/router/app_router.dart`.
- Existing golden setup: `test/screenshots/_screenshot_helpers.dart`, `dart_test.yaml`, `scripts/regenerate-screenshots.sh`, `.github/workflows/flutter.yml`.

## Acceptance criteria
- [x] In `lib/app/core/design/components/`: card, list row, status chip, section header, stat card, progress ring, avatar and avatar stack, empty state, loading state, error state and top bar, built only from tokens.
- [x] Components are plain widgets with no Riverpod or Firebase imports.
- [x] Each component has widget tests, including its interactive keys and semantics.
- [x] Status chips show icon and colour together; status colours appear only for status.
- [x] A "Design gallery" screen, reachable only in the dev build, shows every component in light, dark and 200% text.
- [x] Gallery golden tests run in light, dark and 200% text under a new `design` tag that CI runs on every PR; the goldens are generated on Linux by a script or CI job, not on a Mac. The `screenshots` tag stays manual.
- [x] `docs/design/design-system.md` explains the tokens and when to use each component, with pictures from the gallery.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass, using seams and fakes only; no test initialises Firebase or touches a real project.
- [x] Merges after CI; reaches dev only with the owner's approval for that deploy. Stg and prod wait (Spec Req 3).

## Covers
- User Stories: 3, 9
- Requirements: 13 (components), 17, 18
- Technical Decisions: 2
- Testing Strategy: 5, 9
- Interview Ledger: L3, L15

## Blocked by
#191
