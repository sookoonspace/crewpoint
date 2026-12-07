# Issue #18: Wave 2: go_router 14 → 17

- **State:** closed
- **Opened:** 2026-08-09 by sookoonspace
- **Closed:** 2026-08-17
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/18

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #16

## What to build

Wave 2: upgrade `go_router` 14.8.1 → 17.4.0, three major versions, and adapt the routing layer to whatever the new APIs require. Land as a single commit on `chore/dependency-refresh`.

## Required context

- This project uses a deliberately unusual router pattern that a naive migration will break. `createRouter(...)` in `lib/app/core/router/app_router.dart` is constructed **once** in `_MyAppState.initState` (`lib/main.dart`) and driven by a `_RouterRefresh` `ChangeNotifier` passed as `refreshListenable`. Auth and onboarding changes call `refresh()`; the router is never rebuilt. The commit that introduced this records why: recreating the router on every Riverpod-driven build destroyed modal routes mid-deletion and reproduced a "code-blob + Home" page.
- `onRouteChanged` defers its `currentRouteProvider` write onto a microtask, because GoRouter's `redirect` runs during the widget build phase and Riverpod 3 forbids mutating a provider mid-build. If `go_router` 17 changes when `redirect` fires, re-check this.
- The redirect chain lives at `app_router.dart:86-112` and gates on onboarding then auth, sending unauthenticated users to `/auth` from every location except `/auth` and `/onboarding`.
- Route tree uses nested `GoRoute`s with a shell for the four bottom-nav destinations; `_resolveEventId` rewrites six event-scoped routes. `errorBuilder` renders `_RouterErrorScreen`.
- The 14 journey tests in `test/journeys/` all pump through `createRouter(...)` and are the primary regression signal. `test/app/core/router/app_router_test.dart` includes a parameterized unmatched-route test that exercises `errorBuilder`, and `test/app/core/widgets/event_guard_test.dart` covers the resolve-by-ID grace period.
- Robots use bounded pumps rather than `pumpAndSettle` where a Drift or Firestore mirror keeps emitting; `pumpAndSettle` deadlocks there. Preserve that pattern in any test edits.

## Acceptance criteria

- [ ] `go_router` is at 17.4.0 in `pubspec.yaml` and `pubspec.lock` is committed.
- [ ] The router is still constructed exactly once and still driven by `refreshListenable`. If `go_router` 17 makes that pattern unavailable, the replacement is described in the commit message along with evidence that route stack, modal routes, and scroll position survive an auth-state change.
- [ ] `currentRouteProvider` still updates on navigation without triggering a Riverpod mid-build mutation error.
- [ ] All 14 journey tests in `test/journeys/` pass unmodified, or any modification is justified in the commit message as an intentional API adaptation rather than a weakened assertion.
- [ ] Unmatched routes still render `_RouterErrorScreen` with a working "Go home" action.
- [ ] Stable selector keys following `domain.feature.action` are unchanged.
- [ ] `flutter analyze` reports `No issues found!` and exits 0. (Baseline corrected to **0 issues** by #22 / PR #23 — see Spec #16 requirement 4. It was recorded as 12 against a working tree carrying an uncommitted `pub upgrade` drift.)
- [ ] `flutter test` is green with no net loss of coverage. Any test removed or newly skipped is named in the commit message with a one-line justification.
- [ ] Boot smoke passes on iOS, Android, and Web: 9a signed-out and 9b signed-in, per requirement 9.
- [ ] All three platforms pass. A single-platform failure reverts the whole wave commit.
- [ ] Landed as exactly one commit on `chore/dependency-refresh`.

## Covers

- User Stories: 1, 2, 3
- Requirements: 1, 2, 3, 5, 6, 9, 12, 13
- Testing Strategy: 1, 6, 7
- Interview Ledger: L1, L2

## Blocked by

#17

## Comments

### sookoonspace on 2026-08-17

Completed in PR #28, merged as `04c6636`. Completion details are in the issue body; closing now — this was left open when the PR merged.
