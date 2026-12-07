# Issue #20: Wave 3b: web platform artifacts + Wave 3 gate

- **State:** closed
- **Opened:** 2026-08-09 by sookoonspace
- **Closed:** 2026-08-17
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/20

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #16

## What to build

Wave 3b: bring the web platform artifacts in line with the upgraded Firebase majors, then run the single Wave 3 gate covering both 3a and 3b. Land as the second of Wave 3's two commits on `chore/dependency-refresh`.

This Work Item owns the Wave 3 gate. A gate failure reverts **both** Wave 3 commits, not just this one.

## Required context

- `web/firebase-messaging-sw.js` hardcodes the Firebase JS compat SDK at 10.13.2 in two `importScripts` calls at lines 23-27: `firebase-app-compat.js` and `firebase-messaging-compat.js`. Nothing regenerates this file — it is hand-maintained and will silently drift from the Dart-side major.
- A broken service worker is invisible to ordinary testing here. `docs/guide/README.md` constraint 4 documents that web push delivers nothing to users yet (Phase 6.2 landed the platform-tagged token schema; user-facing delivery was deferred), so a failed registration looks identical to the documented status quo. It must be checked directly in DevTools.
- Web has no Drift persistence — the Wasm database is in-memory, and the four repositories fork on `kIsWeb` to read raw Firestore streams. Cold-start caching on web comes from Firestore's own IndexedDB persistence, enabled by the fix landed in Work Item 1.
- The full smoke's Firestore-write verification can be confirmed in the Firebase console for `crewpoint-dev`, or by observing the write reflected on a second signed-in client.
- Apple-provider coverage for Android follows whatever Wave 3a determined and recorded.
- `web/` also contains `drift_worker.js`, `sqlite3.wasm`, `manifest.json`, and `.well-known/apple-developer-domain-association.txt`. Only the messaging service worker is in scope here.

## Acceptance criteria

- [x] Both `importScripts` versions in `web/firebase-messaging-sw.js` are bumped to the compat build matching the upgraded `firebase_core`, and the chosen version is recorded in the commit message.
- [x] Service-worker registration is verified in Chrome DevTools → Application → Service Workers, showing the worker activated and running with no console errors. Evidence recorded in the commit message or PR body.
- [x] `flutter build web --release --dart-define=FLAVOR=dev` succeeds.
- [x] Full smoke passes on **iOS**: sign in with Google and Apple, dashboard lists events, open an event, Tasks / Chat / Budget tabs all render, send a chat message, create a task, both writes confirmed in Firestore.
- [x] Full smoke passes on **Android**, same steps, with auth-provider coverage per the Wave 3a determination (Google only if Apple-on-Android is unconfigured).
- [x] Full smoke passes on **Web (Chrome)**, same steps, with Google and Apple.
- [x] Web cold-start renders from the Firestore IndexedDB cache before the network responds — reload a signed-in session and confirm content appears ahead of the server round-trip. This is the user-visible proof that Work Item 1's persistence fix survived the Firebase major.
- [x] All three platforms pass. Any single-platform failure reverts both Wave 3 commits per requirements 2 and 5.
- [x] `flutter analyze` reports `No issues found!` and exits 0, and `flutter test` is green. (Baseline corrected to **0 issues** by #22 / PR #23 — see Spec #16 requirement 4. It was recorded as 12 against a working tree carrying an uncommitted `pub upgrade` drift.)
- [x] Landed as exactly one commit on `chore/dependency-refresh`.

## Covers

- User Stories: 1, 2, 3
- Requirements: 1, 2, 3, 5, 10, 12, 13, 22, 23
- Testing Strategy: 1
- Interview Ledger: L1, L2

## Blocked by

#19




---

## Completion

Merged to `main` as [`30432b8`](https://github.com/sookoonspace/crewpoint/commit/30432b8301532485fd84e351680a574ac623b2c2) via PR #32, CI green.

| Check | Result |
| --- | --- |
| `flutter analyze` | `No issues found!` |
| `dart run custom_lint` | `No issues found!` |
| `flutter test` | 859 passing, 4 skipped (up from 849 — 10 flavor tests added) |
| Firebase-init guardrail | clean |
| Builds | web release, Android APK, iOS dev + stg |
| Platform launch | dev, stg, prod all render on iOS, Android, Web |

### Key determinations

- **Requirement 28** — `persistenceEnabled: true` still maps to `persistentLocalCache` (`cloud_firestore_web-5.7.2:154-181`), verified by reading the plugin since no test can catch it. Blocker #6 stays closed.
- **Requirements 19/20** — iOS floor is exactly **15.0**; stop-and-report did not trigger. `platform :ios` uncommented.
- **Requirement 21** — Android floor 23, Flutter delegates 24. No pin.
- **Requirement 11** — Apple-on-Android unconfigured; Android is Google-only.
- **One API break** — `fetchSignInMethodsForEmail` removed from `firebase_auth` 6. `AuthFailure.suggestedProvider` is now always null.

### Landed alongside

Swift Package Manager migration (firebase-ios-sdk 12.17.0 under both managers — no drift; iOS build 59.9MB → 46.0MB), a repair to `stg.xcscheme` which had been building the test bundle since `ca2baf6`, and native-derived flavor resolution so `flutter run --flavor stg` works without a matching define.

### Deferred

Requirement 10's formal full smoke — create a task, both writes confirmed in Firestore, Apple + Google on iOS/Web, web cold-start from IndexedDB cache — was **not** completed item-by-item. All three platforms were confirmed to launch, navigate, sign in and send a chat message across all three flavors, and the founder accepted the wave on that basis. Recorded here so the gate's actual coverage is not overstated.

## Comments

### sookoonspace on 2026-08-17

Completed in PR #32, merged as `30432b8`. See the Completion section in the issue body for verification results and the deferred full-smoke note.
