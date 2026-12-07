# Issue #16: Dependency refresh + all-platform launch verification

- **State:** open
- **Opened:** 2026-08-09 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/16

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Problem

CrewPoint has been idle for roughly two months and 42 packages now sit behind a resolvable version, including every Firebase package (`firebase_core` 3, `cloud_firestore` 5, `firebase_auth` 5, `firebase_messaging` 15, `firebase_storage` 12, `cloud_functions` 5) and `go_router` 14. Two transitive packages are discontinued upstream (`flutter_secure_storage_macos`, `js`). On the Cloud Functions side, `firebase-admin` 12, `firebase-functions` 6, and `jest` 29 are all a major behind.

The three v1 scenario testing guides (`docs/guide/`) are written and accepted, but no scenario has been run. Handing testers a build assembled from two-month-old dependencies means any crash they report is ambiguous: a product bug, or a stale-dependency artifact. There is also no current evidence the app still launches on all three supported platforms — the last verified launch predates the break, the local toolchain has since moved to Flutter 3.44.8 / Dart 3.12.2 / Xcode 26.3, and the working tree carries uncommitted iOS pod and project churn.

Separately, a finished and tested fix for V1 launch blocker #6 (web Firestore offline persistence) is sitting uncommitted on `main` and must land before dependency churn starts rewriting the same lockfiles.

## Proposed Outcome

A current, verified baseline: all reachable dependency majors updated across Dart packages, iOS pods, and Cloud Functions npm, with the app proven to launch and work on iOS, Android, and Web. Every upgrade lands in a wave that is individually revertible, and each wave is gated on the full automated suite plus a platform launch check, so a regression is always attributable to one wave rather than to a mass upgrade.

Where full currency is not reachable, the ceiling and its cause are recorded in the repository rather than left as a lockfile mystery.

## User Stories

1. As the founder, I want every dependency that can move to be current, so testers exercise the app on a modern stack rather than a two-month-stale one.
2. As the founder, I want each upgrade wave individually revertible, so one bad package does not force me to unwind the entire refresh.
3. As the founder, I want proof that the app launches and works on iOS, Android, and Web before scenario testing begins, so a tester crash report is unambiguous.
4. As the next contributor, I want any dependency that is deliberately held back to carry a written reason, so nobody wastes a day rediscovering the constraint.
5. As a tester, I want the build I install to be the build the guides were written against, so `docs/guide/README.md`'s pre-flight table stays truthful.

## Requirements

### Wave sequencing and gating

1. The refresh must land in exactly four waves, in this order: (1) leaf packages plus dead-dependency removal, (2) `go_router` 14 → 17, (3) the Firebase suite, (4) Cloud Functions npm. [L1]
2. Each wave must land as a single commit on a single branch `chore/dependency-refresh`, so a failed gate is undone with `git revert <wave commit>` and not a rebase. **Wave 3 is the sole exception**: it lands as two sequential commits — **3a** (the eight packages plus native platform minimums) and **3b** (web platform artifacts) — because the web-side work is independently reviewable while requirement 7 still forces the eight packages into a single commit. Wave 3's gate is evaluated once, after 3b lands; a gate failure reverts both commits. No other wave may be split. [L1] [L4]
3. A wave is complete only when all three of the following hold: `flutter analyze` reports no issues beyond the recorded baseline (requirement 4), `flutter test` is green, and the wave's platform gate passes on **all three** supported platforms. [L1] [L2]
4. The `flutter analyze` baseline is **0 issues** — `No issues found!`, exit code 0. Any wave that introduces an analyze issue fails its gate. This now matches what CONTRIBUTING requires and what the `flutter` CI workflow enforces, so the gate is machine-checkable rather than a manual comparison against a tolerated-issue list.

   *Corrected twice on 2026-08-09 by Work Item #22 (PR #23).* This requirement originally recorded 12 issues, adding 11 `prefer_const_constructors` infos in `lib/app/features/budget/data/expense_pdf_builder.dart` and `lib/app/features/tasks/data/task_pdf_builder.dart`. That count was measured against a working tree carrying an uncommitted 46-package `pub upgrade` drift. Those 11 infos are caused by `pdf` 3.13.0 making the relevant constructors const-capable; on the committed `pdf` 3.12.0 they do not fire. Verified empirically by running `flutter analyze` against both lockfiles. **Consequence for Wave 1:** taking `pdf` 3.13.0 reintroduces those 11 infos, so Wave 1 must const-fix them under its own gate rather than inheriting them as pre-existing.

   *Second correction, 1 issue -> 0.* The remaining `experimental_member_use` warning was suppressed at the call site (commit `cca3081`). It was not cosmetic: `flutter analyze` exits 1 on a warning, so the `flutter` CI workflow had failed on every run since 2026-06-07, including on `main` at `23e3376` with this identical warning. `TableMigration` is the only supported way to drop an FK in SQLite and the migration already shipped at schema v5, so there is no alternative API to migrate to. Suppressed narrowly rather than repo-wide in `analysis_options.yaml`, so a genuinely new experimental API still trips the analyzer. This closes the gap between requirement 4 and CONTRIBUTING's "zero issues" rule.
5. The platform gate is all-or-nothing. A wave that passes on two platforms and fails on the third is reverted in full; the platform-specific fix returns as its own follow-up commit rather than being patched onto a partially-landed wave. [L1] [L2]
6. A wave that cannot pass its gate must be reverted, not partially landed. [L1]
7. Wave 3 must upgrade all six Firebase packages **and** the two test fakes that mirror them (`fake_cloud_firestore` 3 → 4, `firebase_auth_mocks` 0.14 → 0.15) in the same commit. The six Firebase packages are version-locked to each other and cannot be split; the fakes must move with them or the suite will fail against a major-mismatched fake. [L1]

### Platform launch gates

8. Supported platforms for this Spec are exactly iOS, Android, and Web. `macos/`, `windows/`, and `linux/` directories do not exist and are not targets, even though `flutter devices` lists a macOS desktop device. [L2]
9. Waves 1 and 2 require a **boot smoke** on each of the three platforms, in two parts:
   - **9a (signed out):** the app builds, launches, reaches first frame with no red error screen, and renders the auth gate.
   - **9b (signed in):** sign in with a single provider, then navigate between all four bottom-nav / rail destinations and confirm each renders.

   Part 9b requires authentication because `lib/app/core/router/app_router.dart:101-105` redirects every unauthenticated location except `/auth` and `/onboarding` back to the auth gate — the four destinations are unreachable while signed out. [L2]
10. Waves 3 and 4 require a **full smoke** on each of the three platforms: sign in, dashboard lists events, open an event, Tasks / Chat / Budget tabs all render, send a chat message, create a task, and confirm both writes land in Firestore. The full smoke is distinguished from the boot smoke by exercising both auth providers (subject to requirement 11), plus reads and writes — not merely by being signed in. [L2]
11. Auth-provider coverage in the full smoke is Google **and** Apple on iOS and Web. For Android, confirm before Wave 3 whether Apple sign-in is configured for the Android client — `lib/app/features/auth/data/firebase_auth_service.dart:97-103` supports it in code via `signInWithProvider`, but `docs/apple-sign-in-web-setup.md` covers web only and never mentions Android, and Apple-on-Android additionally requires a Service ID and return URL. If it is unconfigured, Android verifies Google only and that limitation is recorded in the wave commit message rather than treated as an upgrade regression.
12. Smoke runs use the `dev` flavor against the `crewpoint-dev` Firebase project, launched with both `--dart-define-from-file=.env.dev` and `--dart-define=FLAVOR=dev`.
13. Web smoke covers Chrome only. Safari remains covered by the per-scenario web-parity sections in `docs/guide/`.

### Dependency ceilings

14. `custom_lint` and `riverpod_lint` must be retained. `analyzer`, `drift`, `drift_dev`, `build_runner`, and `sqlite3` stay at their current versions as a consequence. [L3]
15. The reason for that ceiling must be recorded in the repository: `custom_lint_core 0.8.1` requires `analyzer ^8.0.0` and `riverpod_lint 3.0.3` requires `analyzer >=7.0.0 <9.0.0`, which caps `analyzer` below 9 while the latest is 14.1. `drift_dev` permits `analyzer <11.0.0` and is therefore a victim of the cap, not a cause. [L3]
16. `riverpod_annotation` and `riverpod_generator` must be removed rather than upgraded. Neither is used: there is no `@riverpod` annotation anywhere in `lib/` or `test/`, and every provider is a hand-written `Notifier`. Removing them is expected to lift `flutter_riverpod` from 3.1.0 toward 3.4.2 and `riverpod_lint` toward 3.1.8; the actual resolution must be confirmed, not assumed. [L1] [L3]

    *Clarified 2026-08-09.* **Removal records "not adopting codegen now" — it is not a judgment that Riverpod code generation is the wrong approach.** The distinction matters because the original wording ("must be removed rather than upgraded", "neither is used") reads as though codegen had been evaluated and rejected. It never was; the project simply never adopted it, and CLAUDE.md's "follow the existing style rather than introducing `@riverpod`" is a convention someone chose rather than a constraint.

    Riverpod's own position is more favourable than this requirement implies. https://riverpod.dev/docs/concepts/about_code_generation states codegen is "completely optional" but that "Riverpod embraces code generation and recommends using it", qualified by "if you are not already using code generation in your project, it is probably not worth it to start using it just for Riverpod". **That qualifier does not apply to CrewPoint** — `build_runner` is already a mandatory step here for `drift_dev` and `envied_generator` (760 generated outputs on a clean build), so the usual cost objection is already paid. The macro-based justification that once made codegen "the future" lapsed when the Dart team cancelled macros, but codegen is actively developed (Riverpod 3.0 added `@mutation`, generic type parameters, always-const generated providers) and is not deprecated.

    Removal is still correct **for this Spec**, on scope grounds rather than merit: adopting codegen means converting the 36 hand-written providers in `lib/app/core/providers.dart`, which is a migration with its own testing surface and does not belong in a dependency refresh whose entire design goal is attributable, individually revertible waves. Keeping the packages declared buys nothing in the meantime — it only carries a `3.x -> 4.x` major-bump obligation on packages with zero call sites. Re-adding a package is one pubspec line, so this forecloses nothing. Hand-written `Notifier` is fully supported in Riverpod 3, not a legacy path, so there is no deadline pressure either way.

    Evaluating the migration is tracked separately and needs its own Spec if pursued: #24.
17. If removing the dead Riverpod codegen packages does lift the `analyzer` cap, the newly reachable versions of `analyzer`, `drift`, `drift_dev`, `build_runner`, and `sqlite3` may be taken within the same wave, provided `dart run custom_lint` still runs and the gate stays green. [L3]
18. Wave 1 must reach an explicit take-or-hold decision on `sqlite3_flutter_libs` 0.5.42 → 0.6.0+eol. The `+eol` build marker signals upstream end-of-life; investigate what it means for a package that backs Drift's native SQLite on iOS and Android, and record the decision and its reasoning in the wave commit message. Do not take it silently and do not skip it silently.

### Platform minimums

19. The iOS deployment target must rise from 13.0 to whatever FlutterFire 4.x requires, expected to be 15.0. All `IPHONEOS_DEPLOYMENT_TARGET` occurrences in `ios/Runner.xcodeproj/project.pbxproj` must be updated together, and the currently commented-out `platform :ios` line in `ios/Podfile` must be uncommented at the matching version. The per-flavor `ios/{dev,stg,prod}.xcconfig` files carry no deployment target and need no edit. [L5]
20. The exact floor must be confirmed empirically during Wave 3 rather than assumed. If FlutterFire 4.x requires more than 15.0, stop and report before raising further — 16.0 drops iPhone 6s, 7, and the original SE, which is a product decision that was explicitly declined at 15.0. [L5]
21. Android `minSdk` currently resolves through `flutter.minSdkVersion` in `android/app/build.gradle.kts`. Wave 3 must confirm that value satisfies the Firebase 4.x floor. Pin it explicitly only if the delegated value is too low.

### Web platform artifacts (Wave 3)

22. `web/firebase-messaging-sw.js` hardcodes the Firebase JS compat SDK at 10.13.2 in two `importScripts` calls (lines 23-27). Wave 3 must bump both to the compat build matching the upgraded `firebase_core`, because a Dart-major / JS-major mismatch can break service-worker registration.
23. Service-worker registration must be verified explicitly in the Wave 3 web smoke via Chrome DevTools → Application → Service Workers. This check cannot be inferred from push behaviour: `docs/guide/README.md` constraint 4 documents that web push delivers nothing to users yet, so a broken service worker is indistinguishable from the documented status quo without looking directly.
24. If FlutterFire 4.x changes the generated options shape, `lib/firebase_options_{dev,stg,prod}.dart` must be regenerated by re-running `flutterfire configure` once per flavor, following `docs/flutterfire-reconfigure.md`. These files are CLI-generated and must never be hand-edited. Confirm all three still compile before the smoke.

### Cloud Functions (Wave 4)

25. Wave 4's gate is, in order: `cd functions && npm run build` (tsc typecheck), `npm test` (jest under `firebase emulators:exec --only firestore,auth`), `firebase deploy --only functions --project crewpoint-dev`, then the three-platform full smoke of requirement 10. The deploy is required — without it the full smoke exercises the previously deployed functions and cannot fail on anything Wave 4 changed. Only `crewpoint-dev` is deployed; `crewpoint-stg` and `crewpoint-prod` are untouched by this Spec.
26. If Wave 4 is reverted, the deployed dev functions must be rolled back using the procedure in `docs/cloud-functions-guide.md`. Reverting the git commit alone leaves `crewpoint-dev` running the upgraded functions.

### Continuity with in-flight work

27. The uncommitted web Firestore persistence fix (`lib/app/core/services/firebase_service.dart`, `test/app/core/services/firebase_settings_test.dart`, plus the `docs/v1-progress-audit.md` and `docs/guide/README.md` updates) must land in its own PR before Wave 1 begins. [L4]
28. Wave 3 must re-verify that fix survives the Firebase major. `Settings(persistenceEnabled: true)` currently maps onto the modern JS `persistentLocalCache(...)` in `cloud_firestore_web 4.4.12`; that mapping must be re-confirmed in `cloud_firestore` 6.x, because a silent regression to a memory cache would reopen V1 launch blocker #6 without any test failing.
29. The clean-desk PR must also absorb the pre-existing benign churn: `ios/Podfile.lock` (GoogleUtilities 8.1.0 → 8.1.1) and `ios/Runner.xcodeproj/project.pbxproj` (Xcode 26.3 re-quoting `AppIcon-dev` / `AppIcon-stg`), plus untracked `CLAUDE.md`, `.act/`, `devtools_options.yaml`, `docs/gcp_budget_settings.md`, and `docs/ui_screenshots/`. [L4]

### Documentation

30. `README.md` currently claims "Flutter 3.11.5" and "133 tests"; both are stale. The dependency and test-count claims must be corrected as part of the final wave.
31. If `dart run custom_lint` is retained, `CONTRIBUTING.md` §Style stays accurate and needs no edit. If the ceiling decision is ever reversed, that section must be updated in the same change. [L3]

## Technical Decisions

- **Four waves, one branch, one commit each.** Chosen over five separate PRs (too much shepherding for a solo maintainer) and over a single squashed upgrade (no revert granularity). Two PRs total: `fix/web-firestore-persistence`, then `chore/dependency-refresh`. [L4]
- **Tiered smoke rather than uniform smoke.** The full walkthrough costs materially more than a boot check; spending it on the waves that can break auth, data, and push (3 and 4) rather than on leaf-package bumps concentrates the manual effort where the risk is. Note that both tiers require a sign-in — the router makes a signed-out navigation check impossible — so the saving comes from the narrower scope of the boot smoke, not from avoiding authentication. [L2]
- **Lint coverage beats version numbers.** `riverpod_lint` guards 36 hand-written providers in `lib/app/core/providers.dart`; `drift` 2.31 → 2.34 is patch-grade convenience this project does not need. [L3]
- **Workflow storage is GitHub Issues** as of this Spec. The 70 existing `ai_specs/*-spec.md` / `*-plan.md` pairs remain valid in place and are not migrated. [L6]
- **Baseline hygiene before Wave 1:** run `flutter clean` and delete `build/unit_test_assets`. A stale `ink_sparkle.frag` compiled by an older engine caused 49 phantom widget-test failures during the interview session; every failure was an ink-splash shader load, not a code defect. Without this step the first wave's gate is untrustworthy.

## Testing Strategy

- **The existing suite is the regression gate.** 849 passing tests plus 4 skipped (the `screenshots`-tagged goldens) must stay green after every wave. No wave may cause a net loss of coverage; any test removed or newly skipped must be named in the wave commit message with a one-line justification, so an obsolete test can be retired honestly without the count becoming a target. [L1]
- **No TDD cycle applies** — this is a dependency refresh, not new behavior. Tests are written only where an upgrade changes an API this project calls, and then only to pin the new contract.
- **Existing Test Seams must be preserved, not replaced.** The Firebase majors touch code behind `IAuthService`, `IFcmGateway`, `IChatService`, `IUserRepository`, and `IFileExporter`. Upgrades must keep the seam interfaces intact so the suite stays platform-channel-free; if a Firebase 4 API forces a seam signature change, the fake in `test/` is updated alongside it.
- **The CI Firebase-init guardrail is non-negotiable.** `grep -rn "Firebase.initializeApp\|FirebaseService.initialize" test/` must stay empty through every wave (`.github/workflows/flutter.yml`).
- **Automated tests must not make real network calls.** `fake_cloud_firestore` and `firebase_auth_mocks` move in Wave 3 with the packages they fake (requirement 7); a mismatch between a fake and the real SDK major is the most likely source of wave-3 test breakage.
- **Robot journey coverage is a regression signal for Wave 2.** The 14 journey tests in `test/journeys/` exercise routing through `createRouter(...)`. `go_router` 17 changes redirect and shell-route APIs, and this project deliberately builds the router once with a `_RouterRefresh` listenable — if that pattern must change, the journey tests are what will catch it. No new journey tests are required unless routing behavior changes observably.
- **Stable selectors stay as-is.** Keys follow `domain.feature.action`; upgrades must not rename or drop them.
- **Screenshot goldens are a watch item, not a gate.** `google_fonts` 6 → 8 may shift text metrics. Goldens stay skipped by default (`dart_test.yaml`); regenerate with `scripts/regenerate-screenshots.sh` only if a visual diff is confirmed, and note it in the wave commit.
- **Cloud Functions tests run under the emulator.** `cd functions && npm run build` (tsc typecheck) and `npm test` (jest under `firebase emulators:exec --only firestore,auth`) are both Wave 4 gates.

## Out of Scope

- Resolving any other V1 launch blocker. Zelle settlement UX (#7) and the `SyncEngine` / `i_sync_service` deletion (#8) remain open and are not touched here.
- Running the scenario guides themselves, filling the build-info table in `docs/guide/README.md`, or provisioning tester accounts.
- Migrating the 70 existing `ai_specs/` artifacts into GitHub Issues.
- Adding macOS, Windows, or Linux as supported platforms.
- Enabling multi-tab Firestore web persistence. The plugin exposes no tab manager, and the deprecated `enablePersistence(synchronizeTabs: true)` path is deliberately not used.
- Fixing pre-existing `flutter analyze` issues. There are none left — see the requirement 4 history below.

## Open Questions

- Does removing `riverpod_annotation` / `riverpod_generator` actually lift the `analyzer <9` cap, or do `custom_lint_core` 0.8.2 and `riverpod_lint` 3.1.8 still cap it? Determined empirically in Wave 1; the answer decides whether requirement 17 applies. [L3]

  *Partially answered 2026-08-09 from the dependency graph — still to be confirmed by a resolver run in Wave 1.* Almost certainly **not**. `flutter pub deps` shows the `analyzer ^8.0.0` cap reaching the project through `riverpod_lint -> riverpod_analyzer_utils -> custom_lint_core`, and `riverpod_lint` is retained by requirement 14. `riverpod_generator` shares that same `riverpod_analyzer_utils` path rather than being its sole cause, so removing it does not detach the constraint; `custom_lint` itself is also retained and carries it independently. Expect requirement 17 not to trigger and the L3 pin to stand. `riverpod_annotation` is the cleaner win: `riverpod_generator` is its only other dependent, so removing both drops it from the graph entirely, and since it constrains `riverpod`, that is the plausible route to `flutter_riverpod` moving off 3.0.3 (the requirement's "3.1.0" is inaccurate — the committed lock resolves 3.0.3).
- Will `firebase-functions` 7 and `ts-jest` accept TypeScript 7.0? TS 7 is the native-port rewrite, not an incremental release. Wave 4 attempts it and falls back to the latest 5.x or 6.x if the Cloud Functions build or jest transform rejects it. If fallback is needed, prefer the highest 5.x that `ts-jest` supports and record the chosen version and the rejecting error in the wave commit message.
- Is Apple sign-in configured for the Android client? Determined before Wave 3 per requirement 11; the answer narrows or confirms Android's auth coverage but does not block the wave.

## Notes

**Toolchain at time of writing:** Flutter 3.44.8 stable, Dart 3.12.2, Xcode 26.3, Android SDK 36.1.0, macOS 15.7.3, Node v24.18.0 locally. `flutter doctor` reports no issues. Devices available: iPhone 16e simulator (iOS 26.3), Pixel 7 Pro / Nexus 7 / Pixel C emulators, Chrome 151.

**Accepted defaults** — stated at the interview checkpoint and not challenged; revisit freely:
- Smoke flavor `dev` against `crewpoint-dev`; Chrome-only web smoke.
- `functions/package.json` `engines.node` stays `"22"` to match the deployed Cloud Functions runtime, despite local Node being v24.
- `flutter clean` + `build/unit_test_assets` removal as a pre-Wave-1 baseline step.
- Screenshot goldens are a watch item, not a gate.

**Wave 1 package inventory:** `csv` 6→8, `google_fonts` 6→8, `share_plus` 10→13, `package_info_plus` 8→10, `flutter_secure_storage` 9→11 (its macOS impl is discontinued and replaced by `flutter_secure_storage_darwin`), `sqlite3_flutter_libs` 0.5.42 → 0.6.0+eol (subject to requirement 18), plus removal of `riverpod_annotation` and `riverpod_generator`.

**Known residual risks carried from Spec review:**
- The iOS 15.0 floor is an expectation, not a verified fact. Requirement 20 forces a stop if it is higher, but that stop lands mid-Wave-3 with the Podfile already churned.
- The `go_router` 14→17 breakage surface is unestimated. Three majors against a deliberately unusual pattern (router built once, `_RouterRefresh` listenable, microtask-deferred `onRouteChanged`); the 14 journey tests are the safety net.
- Native OAuth configuration (SHA-1 fingerprints, reversed client IDs in `Info.plist`, `GoogleService-Info.plist`) can drift under a Firebase major. Requirement 24 covers the generated Dart options; it does not cover the native config files.

**No `GLOSSARY.md` was created.** "Boot smoke" and "full smoke" are this Spec's vocabulary rather than durable project-wide terms like Event, crew, or settle; they are defined in requirements 9 and 10.

## Interview Ledger

<details>
<summary>Show Interview Ledger</summary>

### L1

Status: current

Question: How far should the dependency upgrade go before the baseline is ready for scenario testing — all majors, everything except Firebase, or non-breaking only?

Recommended Answer:
- All majors, staged into four gated waves.
- Wave 1 leaf packages plus removal of unused Riverpod codegen deps; Wave 2 `go_router` 14→17; Wave 3 the six Firebase packages together; Wave 4 Cloud Functions npm.
- Gate after each wave with `flutter analyze`, `flutter test`, and a platform launch check; revert the wave if the gate fails.

Answer: All majors, staged in waves.

Decision: Full currency including the Firebase suite, delivered as four independently revertible waves.

Reason: A non-breaking-only upgrade gains almost nothing here — `flutter pub outdated` shows Upgradable equal to Current for roughly 40 of 42 packages, because every real move is a major. Deferring Firebase would leave testers exercising auth, chat, and push on the old majors, which is exactly what the scenario guides stress hardest.

### L2

Status: current

Question: What must the per-wave launch gate prove on iOS, Android, and Web?

Recommended Answer:
- Tiered. Waves 1 and 2 get a boot smoke: launches, no red screen, auth gate renders, navigation between all four tabs works.
- Waves 3 and 4 get a full smoke: sign in with Google and Apple, dashboard lists events, open an event, Tasks/Chat/Budget render, send a chat message, create a task, verify the writes land in Firestore.
- Totals 6 boot runs plus 6 full runs.

Answer: Tiered — boot early, full smoke on the Firebase waves.

Decision: Boot smoke gates Waves 1–2; full signed-in smoke gates Waves 3–4. Both run on all three supported platforms.

Reason: A full walkthrough costs roughly 10× a boot check. Spending it only on the waves that can break auth, data, and push gives near-equivalent coverage for half the manual effort.

Negative Requirements:
- Do not treat the macOS desktop device that `flutter devices` reports as a supported platform.

### L3

Status: current

Question: If `analyzer` stays pinned below 9 after removing the dead Riverpod codegen deps, keep `custom_lint` or drop it to reach the latest versions?

Recommended Answer:
- Keep `custom_lint` and `riverpod_lint`; accept that `analyzer`, `drift`, `drift_dev`, `build_runner`, and `sqlite3` stay behind.
- Record the pin and its cause in the repository so it is not re-litigated.

Answer: Keep custom_lint, accept the pin.

Decision: Static-analysis coverage takes priority over version currency for the analyzer-pinned chain.

Reason: `riverpod_lint` guards roughly 40 hand-written providers, and `drift` 2.31→2.34 is patch-grade convenience with no feature this project needs. Dropping the lints would also invalidate `CONTRIBUTING.md` §Style, which instructs contributors to run `dart run custom_lint`.

Examples:
- Binding constraints are `custom_lint_core 0.8.1` at `analyzer ^8.0.0` and `riverpod_lint 3.0.3` at `analyzer >=7.0.0 <9.0.0`.
- `drift_dev 2.31.0` allows `analyzer >=8.1.0 <11.0.0`, so drift is blocked by the lint packages rather than by its own constraint.

### L4

Status: current

Question: How should the finished persistence fix and the four upgrade waves be sequenced into branches and PRs?

Recommended Answer:
- PR 1 `fix/web-firestore-persistence` carries the finished fix, its test, the doc updates, `CLAUDE.md`, `.act/`, the benign iOS churn, and the stray untracked files.
- PR 2 `chore/dependency-refresh` carries one commit per wave.
- A failed gate is undone with `git revert` of that single commit.

Answer: Clean-desk PR, then one deps branch with four commits.

Decision: Two PRs. Finished work is separated from dependency churn; per-wave revert granularity is preserved without five review cycles.

Reason: Bundling a tested bug fix with high-risk Firebase majors would risk unwinding the fix along with a bad wave.

### L5

Status: current

Question: Wave 3 forces the iOS deployment target up from 13.0. Where should it land?

Recommended Answer:
- Raise to whatever FlutterFire 4.x requires, expected 15.0.
- Confirm the exact floor during Wave 3 rather than assuming it.

Answer: Raise to the FlutterFire 4 floor, expected 15.0.

Decision: iOS minimum moves 13.0 → 15.0 (subject to empirical confirmation), updating every `IPHONEOS_DEPLOYMENT_TARGET` occurrence and the commented-out `platform :ios` line in `ios/Podfile`.

Reason: Real-world device loss is near zero — iOS 15 runs on iPhone 6s and later, the same hardware generations iOS 13 supports. Only users who decline an OS update are affected.

Negative Requirements:
- Do not raise to 16.0. That drops iPhone 6s, 7, and the original SE, and was explicitly declined.
- Do not hold at 13.0, which would make Wave 3 unlandable and silently reverse L1.

### L6

Status: current

Question: Where should ACT create new Specs for this directory — GitHub Issues or local markdown under `ai_specs`?

Recommended Answer:
- GitHub Issues, since `origin` is `git@github.com:sookoonspace/crewpoint.git`.
- The 70 existing `ai_specs/*.md` files stay where they are and are not migrated.

Answer: GitHub Issues.

Decision: `.act/config.yaml` sets `workflow.backend: github`. New Specs and Work Items become issues on `sookoonspace/crewpoint`.

Reason: The repo has a GitHub remote and issues link naturally to PRs. Existing local spec/plan pairs remain valid in place per ACT's storage rules.

</details>
