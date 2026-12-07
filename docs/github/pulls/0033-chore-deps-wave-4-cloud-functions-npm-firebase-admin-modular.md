# Pull request #33: chore(deps): Wave 4 — Cloud Functions npm + firebase-admin modular API

- **State:** merged
- **Opened:** 2026-08-18 by sookoonspace
- **Closed:** 2026-08-21
- **Merged:** 2026-08-21
- **Branch:** `chore/wave-4-functions-deps`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/33

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Wave 4 of the dependency refresh — the Cloud Functions npm suite — plus the documentation corrections. Implements #21 (Spec #16).

One commit, as the Work Item requires.

| Package | From | To |
| --- | --- | --- |
| `firebase-admin` | 12.7.0 | **14.2.0** |
| `firebase-functions` | 6.6.0 | **7.3.2** |
| `jest` | 29.7.0 | **30.4.2** |
| `@types/jest` | 29.5.14 | **30.0.0** |
| `@types/node` | 22.19.17 | **26.2.0** |
| `@firebase/rules-unit-testing` | 4.0.1 | **5.0.1** |
| `ts-jest` | 29.4.9 | **29.4.12** |
| `tsx` | 4.21.0 | **4.23.12** |
| `firebase-functions-test` | 3.4.1 | **3.5.0** |
| `typescript` | 5.9.3 | **6.0.3** (not 7 — see below) |

`engines.node` stays `"22"`, matching the deployed runtime. Local Node is v24.18.0 and was left alone.

## Deployed to `crewpoint-dev` ✅

The first two attempts failed on `Error: Extensions require the Blaze plan` — a billing state change, not a code failure, aborting during API enablement before anything uploaded. Billing was re-linked and the deploy then succeeded: **all 16 functions updated**, each reporting `Successful update operation`, all still on `nodejs22`. Only `crewpoint-dev` was touched; stg and prod were not deployed.

Worth pulling one line out of the deploy logs, because it is the strongest evidence in this PR:

```
Default STARTUP TCP probe succeeded after 1 attempt for container "worker"
```

The new revisions booted. `initializeApp()` and every modular `firebase-admin` import run at module scope, so a bad migration would have crash-looped the container here rather than anywhere a test could reach. The emulator suite proves behaviour; this proves the real Node 22 runtime loads the new import graph.

The accompanying `Request has invalid method. GET` / `Invalid request, unable to process` log lines are Cloud Run's startup probes hitting callables during the rolling update — they are timestamped alongside the probe successes, and are not invocation failures.

**Still outstanding:** the three-platform smoke (iOS, Android, Web) against the newly deployed functions, exercising a callable path end to end and confirming the write lands in Firestore. That is the last item in #21.

## TypeScript 7 was attempted and rejected by ts-jest

Required by the acceptance criteria. `typescript@7.0.2` installs, but any subsequent install fails to resolve:

```
While resolving: ts-jest@29.4.9
Found: typescript@7.0.2
Could not resolve dependency:
peer typescript@">=4.3 <7" from ts-jest@29.4.9
Conflicting peer dependency: typescript@6.0.3
```

The peer range is `>=4.3 <7` on both 29.4.9 and the current 29.4.12, and `ts-jest@next` is 29.0.0-next.1 — an older prerelease, not a TS 7 track. No ts-jest accepts the Go-based compiler yet.

Fell back to **6.0.3**, the highest release ts-jest accepts.

### TypeScript 6 fallout — two config changes

`tsconfig.json` needed `rootDir: "src"` — TS 6 no longer infers it from the common source directory when `outDir` is set (TS5011).

It also needed an explicit `types: ["node", "jest"]`. TS 6 stopped auto-including every package under `node_modules/@types`; `types` now defaults to `[]`. Without it every test file failed on `Cannot find name 'describe'/'test'/'expect'` — which is worth knowing before the next TS bump lands anywhere else in the repo.

## firebase-admin 14 removed the legacy namespace

The headline break, and why this wave touches 20 source files rather than just `package.json`. v14 deletes the `admin.*` namespace outright (firebase/firebase-admin-node#3164). `initializeApp` still exports from the root, but `admin.firestore()`, `admin.auth()`, `admin.messaging()`, `admin.storage()`, `admin.apps` and every `admin.firestore.*` type are gone.

Each call site moved to the modular entry point, mechanically and with no behaviour change:

```
admin.firestore()                  -> getFirestore()     firebase-admin/firestore
admin.firestore.FieldValue         -> FieldValue                  "
admin.firestore.Timestamp          -> Timestamp                   "
admin.firestore.{Firestore,Query}  -> {Firestore,Query}           "
admin.auth()                       -> getAuth()          firebase-admin/auth
admin.messaging()                  -> getMessaging()     firebase-admin/messaging
admin.storage()                    -> getStorage()       firebase-admin/storage
admin.initializeApp()              -> initializeApp()    firebase-admin/app
admin.apps / admin.app.App         -> getApps() / App             "
```

18 files under `functions/src/`, plus `test/setup.ts` and `test/cloud-functions.test.ts`. Doc comments naming the old API moved with them, as did the new-function template in `docs/cloud-functions-guide.md` — it taught `import * as admin from "firebase-admin"`, which no longer compiles, so anyone following it would have hit the same wall.

## Two test-harness breaks, both from transitive dependencies

**`jose` is ESM-only.** admin 14 pulls jwks-rsa 4, which pulls jose 6 — pure ESM, no CommonJS build. Node 22 loads it through `require(esm)`; Jest's CommonJS runtime cannot, and every suite touching the Admin SDK died on `SyntaxError: Unexpected token 'export'`. Fixed with a narrow `transformIgnorePatterns: ['/node_modules/(?!jose/)']` plus a new `tsconfig.test.json` that widens `rootDir` and enables `allowJs` so ts-jest can transpile it. Nothing else in `node_modules` is transformed, and production is unaffected — the deployed runtime is Node 22, where the plain require works.

**Duplicate `@firebase/app-compat`.** rules-unit-testing 5 pulls firebase 12, whose compat packages declare `@firebase/app-compat: "0.x"` as a *peer*. npm resolved that peer to a hoisted 0.4.2 while `firebase` itself nested 0.5.16 — so `firebase/compat/firestore` registered its component on one instance and `firebase/compat/app` handed out the other. All 30 rules tests failed with `this.getApp(...).firestore is not a function`.

Worth stating how that was diagnosed, because the symptom points at Jest and the cause is not there: the same failure reproduces in plain `node -e`, outside any test runner. It is a dependency-tree problem. `npm dedupe` collapses it to one copy, and the committed lockfile reproduces the deduped tree — verified by wiping `node_modules` and running `npm ci`, which is exactly what `functions.yml` does in CI.

## One override, to keep a real dependency

`firebase-functions-test` 3.5.0 peer-caps `firebase-admin` at `^13` and blocks the 14 upgrade. It is not dead weight — `test/cloud-functions.test.ts` and `test/account/deleteUserAccount.test.ts` `require()` it for `ftest.wrap()` on every callable, which a naive import-grep misses. So it stays, with an `overrides` entry pointing its `firebase-admin` peer at the root version. The 155 tests passing against admin 14 are the evidence that the cap is conservative rather than real.

## firebase-functions 7 needed no code changes

Every breaking change is inapplicable: Node 16 support dropped (we pin 22), `functions.config()` removed (never used — grep is clean), v1 `Event` renamed to `LegacyEvent` (this codebase is v2-only), and `attemptDeadlineSeconds` removed from v2 scheduled functions (neither `onTaskDueScheduled` nor `onDigestSummary` sets it). All exports keep their current signatures. (Incidentally, #21 says "15 functions are exported from functions/src/index.ts" — it then lists 16, and 16 is what deployed. The Function Registry in the guide is the authority.)

## Documentation corrections

`README.md` claimed **Flutter 3.11.5** — that was the Dart SDK constraint from `pubspec.yaml` mislabelled as a Flutter version. Now Flutter 3.47.0 / Dart 3.13.0. The `133 tests` claim in both the quickstart and testing sections is now `859 tests, 4 skipped`.

Three more stale claims sat in the same section and were corrected against the tree rather than from memory: go_router 14 → 17 (Wave 2), Drift schema v4 → v7 (`app_database.dart:149`), and the `build_runner` comment still advertising "Drift + Riverpod codegen" after Wave 1 removed the Riverpod generator.

`CONTRIBUTING.md` §Style was checked and left alone — `custom_lint` and `riverpod_lint` are both still in `pubspec.yaml`, so `dart run custom_lint` remains correct. The Work Item 2 ceiling decision held.

## Verification

| Check | Result |
| --- | --- |
| `cd functions && npm run build` | clean, exit 0 |
| `cd functions && npm test` | **155 passing, 10 suites** — identical to baseline |
| `npm ci` from the committed lock | reproduces the deduped tree |
| `flutter analyze` | `No issues found!` — exit 0 |
| `flutter test` | **859 passing, 4 skipped** |
| `firebase deploy --only functions --project crewpoint-dev` | ✅ 16/16 updated, containers booted |
| CI — `flutter` / `functions` / release-drafter | ✅ all pass |
| Three-platform smoke | ⏸ outstanding — needs devices |

No test was added, removed, or skipped — the 155 are the same 155 that passed on `main` before the upgrade, and the baseline was captured by running them there first.

## A note on the branch

The Work Item says to land on `chore/dependency-refresh`. That branch has an unmerged commit on it — `68dfee9 feat(flavor): derive flavor from the native build so --flavor alone works`, the follow-up Wave 3 explicitly deferred — which a reset would have destroyed. Wave 4 is on its own branch instead, cut from `main`. `chore/dependency-refresh` is untouched.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

https://claude.ai/code/session_01M8VjrSCpnZYbpYLAF8X24g

## Comments

### sookoonspace on 2026-08-21

## iOS smoke ✅ — all three platforms now pass

The last outstanding item from #21 is closed. iOS was run against the functions already
deployed to `crewpoint-dev` on 2026-08-18.

### Callable path exercised end to end

On the iPhone 16e simulator (iOS 26.3), signed in as **Westerninnhamilton — Member** of
the `SmokeTest` event:

| Step | Result |
| --- | --- |
| Create task `Wave4-iOS-smoke`, assigned to self | created; Tasks badge 1 → 2 |
| To Do → In Progress (direct Firestore write) | moved correctly |
| In Progress → Done (**`markTaskComplete` callable**) | Done + strikethrough, badge 2 → 1, no error snackbar |
| Firestore write | `completedAt` / `completedBy` server-stamped |

The task detail then rendered **"Completed Aug 21, 2026 by Westerninnhamilton"**, and the
write was independently confirmed in the Firebase console.

`generateInviteCode` was also confirmed separately on iOS: a fresh `invite-code-test`
event was created as owner and a code was generated successfully. (The `SmokeTest` run
above was performed as a plain Member, where that callable is correctly RBAC-denied.)

### Why this is real evidence, not just a green checkbox

`functions/src/events/markTaskComplete.ts` is the **only** writer of a non-null
`completedBy` anywhere in the codebase — `task_repository.dart:427` only ever writes
`null` on the non-`done` path, and `updateStatus` performs no local Drift upsert when
routing to the callable. So a populated `completed_by` matching the signed-in uid can
only have come from the deployed function:

```
status       = done
completed_by = a80xYn9m65d85zFUg9nRKqStfm53   (== assignee_id, the signed-in user)
completed_at = 2026-08-21 17:19:58 CDT
```

That exercises the firebase-admin 14 modular surface this wave migrated —
`getFirestore()` and `FieldValue.serverTimestamp()` — on the real Node 22 runtime.

### ⚠️ `firebase functions:log` did not show the invocation

Worth recording for the next wave, because it looks like a failure and is not one.
After the successful call above, `firebase functions:log --only markTaskComplete
--project crewpoint-dev` still returned the 2026-08-18 deploy entries as its newest
output — no entry for the invocation. (`-n 400` additionally fails outright with
`Failed to retrieve log entries from Google Cloud`.)

**Absence of a log line is not evidence a callable failed.** Verify against
server-written fields instead. Cause unresolved; most likely a CLI / Cloud Logging
ingestion quirk for gen2 functions rather than a runtime fault.

### Repo gates re-run on this branch

- `flutter analyze` → `No issues found!` (exit 0)
- `flutter test` → **859 passed, 4 skipped**, exit 0 — matching the corrected README claim
- `cd functions && npm run build` → exit 0, no TypeScript errors under TS 6.0.3
- `cd functions && npm test` → **155 passed / 155**, 10 suites, under the firestore+auth emulators

### Bugs found by the smokes — none blocking

#34, #35 and #36 were all surfaced by this wave's smoke passes and were each confirmed
**pre-existing, not Wave 4 regressions**, so the "single-platform failure reverts the
wave commit" clause is not triggered. #36 is the one worth prioritising: due-date
reminders and daily digests have never once been delivered from dev.
