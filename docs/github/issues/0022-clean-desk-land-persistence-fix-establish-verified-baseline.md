# Issue #22: Clean desk: land persistence fix + establish verified baseline

- **State:** closed
- **Opened:** 2026-08-09 by sookoonspace
- **Closed:** 2026-08-10
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/22

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #16

## What to build

Land the finished web-Firestore-persistence fix and accumulated tooling on a `fix/web-firestore-persistence` branch, then establish a verified clean baseline that the four upgrade waves can be measured against.

This Work Item deliberately carries no dependency changes. Its purpose is that every later wave starts from a tree whose analyze output, test count, and build artifacts are known-good.

## Required context

- The persistence fix is already written, tested, and green: `lib/app/core/services/firebase_service.dart` declares `static const Settings firestoreSettings = Settings(persistenceEnabled: true)` and `initialize()` assigns it to `FirebaseFirestore.instance.settings` immediately after `Firebase.initializeApp`. Its contract test is `test/app/core/services/firebase_settings_test.dart`.
- Doc updates already made and awaiting commit: `docs/v1-progress-audit.md` (blocker #6 marked resolved in three places) and `docs/guide/README.md` (constraints 2 and 3 rewritten).
- The iOS diffs in the working tree are benign tool churn, not lost work: `ios/Podfile.lock` is GoogleUtilities 8.1.0 → 8.1.1 from a stray `pod install`, and `ios/Runner.xcodeproj/project.pbxproj` is Xcode 26.3 re-quoting `AppIcon-dev` / `AppIcon-stg` in three build configs.
- `build/unit_test_assets/` can hold a stale `ink_sparkle.frag` compiled by an older engine. When stale, every widget test that triggers a Material ink splash fails with `Unsupported runtime stages format version. Expected 2, got 1`. This produced 49 phantom failures before being cleared; deleting the directory regenerates it.
- CONTRIBUTING requires Conventional Commits, a feature branch, and at least one release-drafter label (`feature` / `fix` / `docs` / `chore` / `breaking`).

## Acceptance criteria

- [x] Branch `fix/web-firestore-persistence` exists off `main` and contains the persistence fix, its test, and both doc updates.
- [x] The same branch commits `CLAUDE.md`, `.act/config.yaml`, `.act/workflow.md`, `ios/Podfile.lock`, `ios/Runner.xcodeproj/project.pbxproj`, `devtools_options.yaml`, `docs/gcp_budget_settings.md`, and `docs/ui_screenshots/`.
- [x] `flutter clean` has been run and `build/unit_test_assets` deleted at least once before the verification below.
- [x] `flutter analyze` output is captured and matches the recorded baseline exactly: 11 `prefer_const_constructors` infos in `lib/app/features/budget/data/expense_pdf_builder.dart` and `lib/app/features/tasks/data/task_pdf_builder.dart`, plus 1 `experimental_member_use` warning at `lib/app/core/database/app_database.dart:172`. Any deviation is corrected or the Spec baseline is updated in the same commit.
  - Satisfied via the escape clause: **the Spec baseline was updated.** Actual output is 1 issue (the `experimental_member_use` warning only). The 11 `prefer_const_constructors` infos existed only because the working tree carried an uncommitted 46-package `pub upgrade` drift; they are caused by `pdf` 3.13.0 making those constructors const-capable and do not fire on the committed `pdf` 3.12.0. Verified by analyzing both lockfiles. Spec #16 requirement 4 and its Out of Scope entry now record a 1-issue baseline.
- [x] `flutter test` reports 849 passing and 4 skipped on the clean tree.
- [x] `grep -rn "Firebase.initializeApp\|FirebaseService.initialize" test/` returns nothing.
- [x] A PR is open against `main` with a release-drafter label applied.
- [x] No `pubspec.yaml` dependency version is changed by this Work Item.

## Covers

- User Stories: 5
- Requirements: 4, 27, 29
- Testing Strategy: 1
- Interview Ledger: L4, L6

## Blocked by

None - ready to start



---

## Completion

Delivered on branch `fix/web-firestore-persistence`, commit `926b4ab`, PR #23 (label `bug` — release-drafter's Fixes category; the repo has no `fix` label, only GitHub's defaults).

**Verified on a clean tree** (`flutter clean` + `rm -rf build/unit_test_assets` + `flutter pub get` + `dart run build_runner build --delete-conflicting-outputs`):

| Check | Result |
| --- | --- |
| `flutter analyze` | 1 issue — `experimental_member_use` at `lib/app/core/database/app_database.dart:172` |
| `flutter test` | 849 passing, 4 skipped |
| `grep -rn "Firebase.initializeApp\|FirebaseService.initialize" test/` | no matches |
| `pubspec.yaml` dependency versions | unchanged |

**`pubspec.lock` decision (not covered by any acceptance criterion).** The working tree carried a 46-package `pub upgrade` drift (`pdf` 3.12→3.13, `build_runner` 2.13→2.15, `lottie` 3.3→3.5, `xml` 6.6→7.0, …). It was reverted: that is Wave 1's work and belongs in Wave 1's individually revertible commit per Spec requirement 2. What landed is the 4-package delta the current Flutter SDK forces on `flutter pub get` — `meta` 1.17.0→1.18.0, `test` 1.30.0→1.31.0, `test_api` 0.7.10→0.7.11, `test_core` 0.6.16→0.6.17.

**Carried into Wave 1.** Taking `pdf` 3.13.0 will reintroduce the 11 `prefer_const_constructors` infos, which Wave 1 must const-fix under its own gate rather than inherit as pre-existing.

### Follow-up landed on the same branch: CI is green

Commit `cca3081` suppresses the `experimental_member_use` warning at `lib/app/core/database/app_database.dart:172`.

Discovered while waiting on PR #23's checks: `flutter analyze` exits 1 on a warning, so the `flutter` CI workflow had failed on **every** run since 2026-06-07 — including on `main` at `23e3376`, which fails with this identical single warning. CONTRIBUTING requires zero analyze issues and CI enforces it, so the Spec's tolerated-issue baseline was structurally incompatible with a green gate; all four dependency-refresh waves would have inherited red CI.

`TableMigration` is the only supported way to drop an FK in SQLite and this migration already shipped at schema v5, so there is no alternative API to migrate to. Suppressed narrowly at the call site rather than repo-wide in `analysis_options.yaml`, so a genuinely new experimental API still trips the analyzer.

This is a deliberate scope stretch beyond this Work Item's acceptance criteria — approved rather than assumed. Spec #16 requirement 4 now records a **0-issue** baseline, and its Out of Scope entry is updated to match.

**Final CI on PR #23:** `flutter` pass, `web-build` pass, `update_release_draft` pass.

## Comments

### sookoonspace on 2026-08-10

Completed. Squash-merged to `main` as [`1e89c16`](https://github.com/sookoonspace/crewpoint/commit/1e89c16537360e2a2f48f57601fecbe891f0245e) via PR #23, with all three CI checks green (`flutter`, `web-build`, `update_release_draft`).

All 8 acceptance criteria are met. Two deviations from the Work Item as written, both recorded in the issue body and in Spec #16:

1. **`pubspec.lock`** — the 46-package `pub upgrade` drift was reverted rather than committed; only the 4-package delta the Flutter SDK forces on `pub get` landed. The drift is Wave 1's work and belongs in Wave 1's revertible commit.
2. **Analyze baseline 12 -> 0** — the 11 `prefer_const_constructors` infos existed only under the drifted lock (`pdf` 3.13.0), and the remaining `experimental_member_use` warning was suppressed because it had been failing the `flutter` CI workflow on every run since 2026-06-07, `main` included.

Spec #16 requirement 4 and its Out of Scope entry are updated. Wave 1 must const-fix the 11 `pdf` infos when it takes 3.13.0, since a 0-issue baseline no longer tolerates them.
