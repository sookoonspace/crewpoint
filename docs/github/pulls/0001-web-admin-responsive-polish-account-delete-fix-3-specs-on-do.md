# Pull request #1: Web admin + responsive polish + account-delete fix (3 specs on docs/readme-refresh)

- **State:** merged
- **Opened:** 2026-04-29 by sookoonspace
- **Closed:** 2026-05-08
- **Merged:** 2026-05-08
- **Branch:** `docs/readme-refresh`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/1

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What's in this PR

`docs/readme-refresh` is acting as a stacked working branch for three specs that landed sequentially. All commits are pushed.

### 1. Web admin Phases 1–2 (original scope)
- `ResponsiveShell` (NavigationBar <720 / NavigationRail ≥720; body slot keyed so branch state survives the breakpoint).
- Dev-hosting smoke (`firebase.json` + `.firebaserc` for `crewpoint-dev`; conditional Drift; flavor-aware predeploy).
- Repo polish + CI (`LICENSE`, `CONTRIBUTING.md`, PR template, `CHANGELOG.md`, `.github/workflows/{flutter,web-build,functions,release-drafter}.yml`, README badges + Screenshots placeholder).
- Phases 3–6 of `ai_specs/web-admin-reporting-plan.md` are **not** in this PR.

### 2. Web responsive polish (`ai_specs/web-responsive-polish-plan.md`)
- New `Breakpoints` constants (M3 600/840/1200/1600 + canonical 24/40 padding helper).
- New `ContentMaxWidth` widget + `FormCardShell` (Card on desktop only).
- `ResponsiveShell._railBreakpoint` 720 → 840 (M3 medium → expanded boundary).
- 14 routed screens wrapped per category clamps (forms 480, lists 720, details 960, markdown 720). Profile + EventDashboard heroes stay full-bleed via `SliverConstrainedCrossAxis`.
- Chat bubble width fixed-cap 540 (75% × 720) instead of viewport math (deliberate divergence from the spec's `LayoutBuilder` recommendation; rationale: avoid N rebuilds on resize).
- Layout-regression tests at three viewport classes per category; existing journey tests stay green.

### 3. Account-delete flow fix (`ai_specs/account-delete-flow-fix-plan.md`)
Server-side data wiping but the Firebase Auth user surviving + the dialog navigating onto a GoRouter \"route blob + Home link\" page on iOS.

- **Phase 1 (thin slice)**: GoRouter `errorBuilder` + friendly `_RouterErrorScreen`; `onboardingCompleteKey` promoted to public; `AccountDeletionService._clearLocalData` re-pins the onboarding flag after `secureStorage.deleteAll()` so re-signup on the same device doesn't force onboarding again.
- **Phase 2**: `executeAccountDeletion` now returns `Future<({String? errorCode, String? message})>` with stage-typed codes (`firestoreCleanupFailedCode` / `storageCleanupFailedCode` / `authDeleteFailedCode` / `unauthenticatedCode` / `unknownCode`). `DeleteAccountDialog` collapsed to steps 0/1/2 — no step 3, no Lottie, no `Future.delayed`. **The dialog NEVER calls `Navigator.pop` or `context.go` on the CF-success path** — Firebase Auth's token revocation flips `authProvider` to `Unauthenticated`, `main.dart` rebuilds `MaterialApp.router`, and the global GoRouter redirect routes to `/auth`. The dialog is the passenger; mounted-guards short-circuit cleanly. `ref.listenManual<AuthState>` only pops on step 0/1 (sign-out-elsewhere case).
- **Phase 3**: Cloud Function `deleteUserAccount` wraps `auth.deleteUser` in `deleteAuthUserWithRetry` (3 attempts, 250 ms linear backoff; exported for unit testing). Stage-specific `HttpsError` throws (`details.stage = 'firestore' | 'storage' | 'auth'`, `details.code` matching the client-side codes). Storage failures stay non-fatal. Structured info logs at every stage transition.

### Verification

- `flutter analyze` — clean.
- `flutter test` — **241 tests pass** (was 138 at the original PR; Web responsive polish added 18, account-delete fix added 13).
- `npm --prefix functions test` — **61 tests pass** (55 prior + 6 new for retry helper + auth-stage exhaustion).
- `cd functions && npm run build` — clean.

### Manual smoke gates (still pending — user-only)

- [ ] Open the app on iOS (and web + Android if Phase 1 of the account-delete plan confirms cross-platform reproduction). Run delete-account flow per provider available (email / Google / Apple). Verify:
  - Land on `/auth` after success.
  - Firebase Console: Auth user GONE, `users/{uid}` GONE, `users/{uid}/private/profile` GONE, Storage `users/{uid}/` GONE.
  - Cancel re-auth at OAuth sheet → step 1 with error copy; account still alive.
  - Force CF failure (e.g. disable network briefly) → step 1 with typed-error copy.
  - Hit an unmatched route → `_RouterErrorScreen` shows; \"Go home\" → `/dashboard`.
  - Re-signup immediately after deletion on the same device → land on `/dashboard`, NOT `/onboarding`.
- [ ] `flutterfire configure` rerun + dev-hosting deploy smoke (web admin Phase 1 carryover).
- [ ] CI green on this PR (web admin Phase 2 carryover).

### Followups tracked in `ai_specs/todo.md`

- Real-device root-cause reproduction for the account-delete iOS bug (Phase 1 investigation deferred — Claude couldn't run iOS/web/Android repros). Reconciliation B (hidden CF call site) ruled out by static check; A (memory-fuzz) and C (two separate incidents) remain open.
- Spec-only injected-failure tests for firestore + auth-2-then-succeed paths (need an injectable seam not yet in source).
- Web responsive polish followups: DashboardScreen FAB position at large viewports, `event_detail_screen.dart` cleanup, MarkdownRenderScreen layout test reattachment.

### Out of scope (per spec)

- Already-orphaned accounts (Auth user alive, Firestore/Storage gone) — pre-launch, real population effectively zero.
- Auth-first ordering — rejected; Firestore-first sequence is correct.
- Two-phase tombstone-then-async-sweep — rejected; synchronous flow chosen.
- Web admin Phases 3–6 (PDF/CSV reporting, prod hosting + CORS, marketing microsite, Apple sign-in) — separate PRs.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
