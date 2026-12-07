# Issue #17: Wave 1: leaf packages + dead-dependency removal

- **State:** closed
- **Opened:** 2026-08-09 by sookoonspace
- **Closed:** 2026-08-17
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/17

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #16

## What to build

Wave 1 of the dependency refresh: upgrade the leaf packages that carry no cross-package version locking, delete the unused Riverpod codegen dependencies, and resolve the `sqlite3_flutter_libs` end-of-life question. Land as a single commit on `chore/dependency-refresh`.

Packages in scope: `csv` 6→8, `google_fonts` 6→8, `share_plus` 10→13, `package_info_plus` 8→10, `flutter_secure_storage` 9→11, and `sqlite3_flutter_libs` 0.5.42 → 0.6.0+eol subject to the decision below. Removals: `riverpod_annotation`, `riverpod_generator`.

## Required context

- `riverpod_annotation` and `riverpod_generator` are genuinely unused: there is no `@riverpod` annotation anywhere in `lib/` or `test/`. All 36 providers in `lib/app/core/providers.dart` are hand-written `Provider` / `NotifierProvider` / `StreamProvider.family` declarations. Removing them is expected to lift `flutter_riverpod` from 3.1.0 toward 3.4.2 and `riverpod_lint` toward 3.1.8 — confirm the actual resolution rather than assuming it.
- The analyzer ceiling is caused by two packages: `custom_lint_core 0.8.1` requires `analyzer ^8.0.0`, and `riverpod_lint 3.0.3` requires `analyzer >=7.0.0 <9.0.0`. `drift_dev 2.31.0` permits `analyzer >=8.1.0 <11.0.0`, so drift is blocked by the lint packages rather than by its own constraint.
- `flutter_secure_storage` 11 replaces the discontinued `flutter_secure_storage_macos` with `flutter_secure_storage_darwin`. The project has no `macos/` target, but the transitive dependency still resolves.
- `flutter_secure_storage` is consumed via the `SecureStorageService` seam (`lib/app/core/services/secure_storage_service.dart`), wired at `providers.dart` `secureStorageProvider` and used by `OnboardingNotifier`. Check its API surface against v11.
- `share_plus` and `printing` are both consumed through `IFileExporter` (`lib/app/core/services/file_export_service.dart` + `_native.dart` / `_web.dart`). Tests override this seam with a recording fake (`test/harness/recording_file_exporter.dart`).
- `google_fonts` feeds `AppTypography.textTheme(...)`, which feeds `AppTheme.light()/dark()`. A metrics shift here is what would move the screenshot goldens.
- `*.g.dart` is gitignored, so `dart run build_runner build --delete-conflicting-outputs` must be re-run after the dependency change before analyze or test.
- **Prefer targeted `pubspec.yaml` edits plus `flutter pub get` over a broad `flutter pub upgrade`.** A blanket upgrade pulls `pdf` 3.12.0 -> 3.13.0 and `printing` 5.14.3 -> 5.15.0 along with the in-scope packages, even though neither is in this wave. `pdf` 3.13.0 makes several constructors const-capable, which surfaces **11 `prefer_const_constructors` infos** in `lib/app/features/budget/data/expense_pdf_builder.dart` (7) and `lib/app/features/tasks/data/task_pdf_builder.dart` (4). Against the corrected **0-issue** baseline those now fail the gate outright rather than blending into a tolerated list. This is exactly the drift that #22 reverted, so it is a known trap rather than a hypothetical. If a broad upgrade is taken deliberately, const-fix all 11 call sites in the same commit and say so in the commit message.

## Acceptance criteria

- [x] `csv`, `google_fonts`, `share_plus`, `package_info_plus`, and `flutter_secure_storage` are at the versions listed above in `pubspec.yaml`, and `pubspec.lock` is committed.
- [x] `riverpod_annotation` and `riverpod_generator` no longer appear in `pubspec.yaml`.
- [x] An explicit take-or-hold decision on `sqlite3_flutter_libs` 0.6.0+eol is recorded in the commit message, stating what the `+eol` marker means for a package backing Drift's native SQLite on iOS and Android, and the reasoning. Neither taking nor skipping it silently is acceptable.
- [x] The post-removal resolution of `flutter_riverpod`, `riverpod_lint`, and `analyzer` is recorded in the commit message. If the `analyzer <9` cap lifted, the newly reachable `analyzer` / `drift` / `drift_dev` / `build_runner` / `sqlite3` versions are taken in this same commit; if it did not, the commit message says so.
- [x] `dart run custom_lint` still runs and reports no new issues.
- [x] The analyzer ceiling and its cause are written into the repository (`CLAUDE.md` dependency notes or a comment in `pubspec.yaml`) so it is discoverable without reading this issue.
- [x] `flutter analyze` reports `No issues found!` and exits 0. (Baseline corrected to **0 issues** by #22 / PR #23 — see Spec #16 requirement 4. It was recorded as 12 against a working tree carrying an uncommitted `pub upgrade` drift.)
- [x] `flutter test` is green with no net loss of coverage. Any test removed or newly skipped is named in the commit message with a one-line justification.
- [x] Boot smoke passes on iOS, Android, and Web: 9a signed-out (builds, launches, first frame, no red error screen, auth gate renders) and 9b signed-in (sign in with one provider, navigate all four bottom-nav / rail destinations, each renders).
- [x] All three platforms pass. A single-platform failure reverts the whole wave commit.
- [x] Landed as exactly one commit on `chore/dependency-refresh`.

## Covers

- User Stories: 1, 2, 3, 4
- Requirements: 1, 2, 3, 5, 6, 8, 9, 12, 13, 14, 15, 16, 17, 18
- Testing Strategy: 1, 2, 3, 4, 7, 8
- Interview Ledger: L1, L2, L3

## Blocked by

#22





---

## Completion

Gate met on all three platforms. Branch `chore/dependency-refresh`, wave commit `29aec81`, PR #26.

### Verification

| Check | Result |
| --- | --- |
| `flutter analyze` | `No issues found!` — exit 0 |
| `dart run custom_lint` | `No issues found!` |
| `flutter test` | 849 passing, 4 skipped — no test added, removed, or skipped |
| Boot smoke 9a — iOS / Android / Web | pass |
| Boot smoke 9b — iOS / Android / Web | pass — Home, Tasks, Chat, Budget, Profile all render |

Auth coverage exceeded 9b's single-provider minimum: Google, Apple (iOS), and email/password all verified.

### Deviations from this Work Item as written

**`flutter_secure_storage` landed at ^10.3.1, not 11.** 11.0.0 raises `compileSdk` to 37, unreachable here: AGP 8.11.1 emits the legacy `android-37` target hash while Google publishes only minor-API-level platforms (`android-37.0` / `37.1` / `37.2-beta`). No SDK install resolves it — it needs an AGP that understands minor API levels, which is a build-toolchain upgrade outside a leaf-package wave. 10.3.1 still ships `flutter_secure_storage_darwin`, which was the stated reason for the bump; 11's `minSdk` 24 is already Flutter's default. Tracked as #25.

**`sqlite3_flutter_libs` HELD at 0.5.x** (requirement 18). `0.6.0+eol` is an intentionally emptied package — upstream removed all its code because `sqlite3` 3.x bundles the native libraries. Taking it deletes the native SQLite build integration Drift depends on. The real migration needs `drift >= 2.32.1` → `analyzer >= 10.0.0`, blocked by the analyzer ceiling. The hold is forced, not cautious.

**Requirement 17 does not apply.** Removing the codegen packages lifted nothing — `flutter_riverpod` 3.0.3, `riverpod_lint` 3.0.3, `analyzer` 8.4.0, `drift` 2.31.0, `build_runner` 2.13.1, `sqlite3` 2.9.4 all unchanged. `riverpod_lint` pulls the same `riverpod_analyzer_utils -> custom_lint_core` path `riverpod_generator` did, and `custom_lint` carries it independently. (Requirement 16 also recorded `flutter_riverpod` at 3.1.0; the lock had 3.0.3.)

### Also on the branch

`80decc7` commits `android/gradle.properties` — `android.builtInKotlin=false` and `android.newDsl=false`, added by Flutter's Gradle migrator on the first Android build. Kept out of the wave commit deliberately so a wave revert doesn't strip flags that `flutter run` immediately re-adds.

### Still open

Apple sign-in on the **Android** client remains unverified — Spec requirement 11's open question for Wave 3. Apple was tested on iOS only, which does not settle it.

## Comments

### sookoonspace on 2026-08-17

Completed in PR #26, merged as `8a2b027`. Completion details are in the issue body; closing now — this was left open when the PR merged.
