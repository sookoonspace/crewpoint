# Pull request #26: chore(deps): Wave 1 — leaf packages + remove unused Riverpod codegen

- **State:** merged
- **Opened:** 2026-08-10 by sookoonspace
- **Closed:** 2026-08-10
- **Merged:** 2026-08-10
- **Branch:** `chore/dependency-refresh`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/26

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Wave 1 of the dependency refresh. Implements #17 (Spec #16).

Two commits: the wave itself (`29aec81`) and one piece of unrelated toolchain churn kept separate (`80decc7`) so `git revert` on the wave doesn't drag it out.

## Upgrades

| Package | From | To |
| --- | --- | --- |
| `csv` | ^6.0.0 | **^8.0.0** |
| `google_fonts` | ^6.2.1 | **^8.2.1** |
| `share_plus` | ^10.1.4 | **^13.3.0** |
| `package_info_plus` | ^8.3.0 | **^10.2.1** |
| `flutter_secure_storage` | ^9.2.4 | **^10.3.1** |

Removed: `riverpod_annotation`, `riverpod_generator` — both entirely unused (no `@riverpod` anywhere; every provider is a hand-written `Notifier`).

## Source changes forced by the upgrades

**`csv` 7 was a complete library rewrite.** `ListToCsvConverter` no longer exists. `expense_csv_builder.dart` now uses `Csv(lineDelimiter: '\n').encode(rows)`. The explicit `lineDelimiter` matters — csv 8 defaults to `\r\n` while this export has always emitted `\n`. Output is unchanged: `expense_csv_builder_test.dart` asserts the header line and RFC-4180 quoting byte-for-byte and passes untouched.

**`share_plus` 11 replaced the static helpers** with `SharePlus.instance.share(ShareParams(...))`. Both call sites migrated — `file_export_service_native.dart` (files + `fileNameOverrides`) and `add_member_sheet.dart` (text). The old API is only deprecated in 13, but deprecation infos fail the 0-issue analyze gate.

`google_fonts` 8 and `package_info_plus` 10 needed no source changes.

## Three deviations from the Work Item as written

**1. `flutter_secure_storage` stops at 10.3.1, not 11.** 11.0.0 raises `compileSdk` to 37, which this build cannot reach: AGP 8.11.1 emits the legacy `android-37` target hash while Google now publishes only minor-API-level platforms (`android-37.0` / `37.1` / `37.2-beta`). No SDK install fixes it — it needs an AGP that understands minor API levels, which is a build-toolchain upgrade and doesn't belong in a leaf-package wave. 10.3.1 still delivers the stated reason for the bump: it ships `flutter_secure_storage_darwin`, so the discontinued `flutter_secure_storage_macos` is gone. Version 11's other change, `minSdk` 24, is already Flutter's default. Tracked as #25.

**2. `sqlite3_flutter_libs` HELD at 0.5.x** (requirement 18's take-or-hold decision). `0.6.0+eol` is not a version bump — upstream deprecated the package and deliberately removed all its code, because `sqlite3` 3.x ships the native libraries itself. Taking it would delete the iOS/Android native SQLite build integration Drift depends on. The genuine migration is `sqlite3` 2.x → 3.x, requiring `drift >= 2.32.1`, whose `drift_dev` requires `analyzer >= 10.0.0` — unreachable under the analyzer ceiling. The hold is forced, not merely cautious.

**3. Requirement 17 does not apply.** Removing the codegen packages lifted **nothing**: `flutter_riverpod` 3.0.3, `riverpod_lint` 3.0.3, `analyzer` 8.4.0, `drift` 2.31.0, `build_runner` 2.13.1, `sqlite3` 2.9.4 all unchanged. The cap survives because `riverpod_lint` pulls the same `riverpod_analyzer_utils → custom_lint_core` path `riverpod_generator` did, and `custom_lint` carries it independently. Requirement 16's expected lift to `flutter_riverpod` 3.4.2 never had a mechanism. (It also recorded `flutter_riverpod` at 3.1.0; the lock had 3.0.3.)

## Documentation

The analyzer ceiling and the `+eol` trap are now written into the repo at both points of use — comment blocks in `pubspec.yaml` at the constraints, and a "Dependency ceilings" section in `CLAUDE.md`.

`CLAUDE.md` also gains a Conventions rule: **`pubspec.yaml` constraints carry the exact resolved version, never a rounded floor**, so a constraint always describes the version actually verified.

## Gate

| Check | Result |
| --- | --- |
| `flutter analyze` | `No issues found!` — exit 0 |
| `dart run custom_lint` | `No issues found!` |
| `flutter test` | **849 passing, 4 skipped** — no test added, removed, or skipped |
| Boot smoke 9a — iOS / Android / Web | **pass** (builds, launches, first frame, no red screen, auth gate) |
| Boot smoke 9b — iOS / Android / Web | **pass** (signed in; Home, Tasks, Chat, Budget, Profile all render) |

Auth coverage exceeded requirement 9b's single-provider minimum: Google, Apple (iOS), and email/password all verified. Apple-on-Android remains unanswered — that's Spec requirement 11's open question for Wave 3, and testing Apple on iOS doesn't settle it.

Wave 2 (`go_router` 14 → 17, #18) is unblocked once this lands.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

https://claude.ai/code/session_01M8VjrSCpnZYbpYLAF8X24g
