# Issue #208: Design refresh: finish the migration

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-20
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/208

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #186

## What to build
Remove every second source of style, switch the guard test fully on, and leave the docs describing the design system as the only way to style the app.

## Required context
- Spec #186 Req 14–16, 18, 19; Technical Decision 3.
- The deprecated forwarders and the guard test's temporary list from the foundation Work Item.
- `lib/app/core/widgets/` leftovers; CLAUDE.md "UI conventions".

## Acceptance criteria
- [ ] `AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppSizes`, `AppDurations`, `AppIcons` and their files are deleted; `app_assets.dart` stays in `lib/app/core/constants/`.
- [ ] Widgets in `lib/app/core/widgets/` replaced by design-system components are deleted; nothing outside `lib/app/core/design/` is a second source of style.
- [ ] The guard test's temporary list is empty and removed; only listed exceptions remain.
- [ ] `docs/design/design-system.md` is complete; the mockups are marked as superseded by the code for built screens (Req 19).
- [ ] CLAUDE.md's "UI conventions" section is rewritten for `lib/app/core/design/`.
- [ ] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass, using seams and fakes only; no test initialises Firebase or touches a real project.
- [ ] Merges after CI; reaches dev only with the owner's approval for that deploy. Stg and prod wait (Spec Req 3).
- [ ] After this lands on dev, the owner's full Stage 1 test runs on the new interface (Req 1).

## Covers
- User Stories: 3, 9
- Requirements: 1, 14, 15, 16, 18, 19
- Technical Decisions: 3
- Interview Ledger: L1, L3, L8, L18, L19

## Blocked by
#199, #200, #201, #202, #203, #204, #205, #206, #207
