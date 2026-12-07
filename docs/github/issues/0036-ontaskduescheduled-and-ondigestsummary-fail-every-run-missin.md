# Issue #36: onTaskDueScheduled and onDigestSummary fail every run: missing collection-group indexes

- **State:** closed
- **Opened:** 2026-08-19 by sookoonspace
- **Closed:** 2026-08-21
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/issues/36

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Both scheduled Cloud Functions have been failing on **every single run** in `crewpoint-dev` for at least a month. Neither has ever done its job there.

Found while reading deploy logs during the Wave 4 smoke (#21 / PR #33). **Not a Wave 4 regression** — see the dating below.

## What's failing

`onTaskDueScheduled` (every 15 min):

```
Error: 9 FAILED_PRECONDITION: The query requires a COLLECTION_GROUP_ASC index
for collection tasks and field dueDate.
```

`onDigestSummary` (every 60 min):

```
Error: 9 FAILED_PRECONDITION: The query requires a COLLECTION_GROUP_ASC index
for collection private and field notificationPrefs.dailyDigest.
```

Both throw before doing any work, so **no due-date reminders and no daily digests have ever been delivered from dev.**

## Not caused by the Wave 4 upgrade

The oldest `onTaskDueScheduled` failure still in the retained log window is **2026-07-20T20:41:08Z** — a month before Wave 4 deployed (2026-08-18T13:58Z). Same error text, same missing index. The upgrade neither introduced nor worsened this.

## Cause

The two queries are collection-group queries filtered/ordered on a single field. Firestore does not serve those from the automatic single-field indexes; each needs an explicit **collection-group scope exemption**, declared under `fieldOverrides`.

`firestore.indexes.json` declares one composite index (`event_invites`) and:

```json
"fieldOverrides": []
```

Neither `dueDate` nor `notificationPrefs.dailyDigest` appears anywhere in the file. So `firebase deploy --only firestore:indexes` has never had anything to create, and the indexes have never existed in any environment. **`crewpoint-stg` and `crewpoint-prod` are almost certainly in the same state** — worth confirming before V1.

## Fix

Add `fieldOverrides` entries with `COLLECTION_GROUP` scope for both fields, then deploy indexes:

```jsonc
"fieldOverrides": [
  {
    "collectionGroup": "tasks",
    "fieldPath": "dueDate",
    "indexes": [
      { "order": "ASCENDING",  "queryScope": "COLLECTION_GROUP" },
      { "order": "DESCENDING", "queryScope": "COLLECTION_GROUP" }
    ]
  },
  {
    "collectionGroup": "private",
    "fieldPath": "notificationPrefs.dailyDigest",
    "indexes": [
      { "order": "ASCENDING", "queryScope": "COLLECTION_GROUP" }
    ]
  }
]
```

```bash
firebase deploy --only firestore:indexes --project crewpoint-dev
```

The console links in the error messages will also create them, but doing it that way leaves the repo still not declaring them, so the next fresh project breaks identically. Declare them in `firestore.indexes.json`.

Exact field paths and sort directions should be read off the two queries — `onTaskDueScheduled.ts:82-90` (`collectionGroup('tasks')` with `where('dueDate', '>=' / '<=')`) and `onDigestSummary.ts:134-140` (`collectionGroup('private')`) — rather than copied from the snippet above.

## Why it went unnoticed

Both are scheduled triggers with no user-visible surface when they fail: nobody gets a notification, and nothing in the app indicates one was due. `docs/cloud-functions-guide.md` lists both in the Function Registry as deployed and working. The emulator suite doesn't catch it either — the Firestore emulator serves collection-group queries without requiring the index, so `npm test` is green against queries that cannot run in production.

That last point is the more general lesson: **emulator-green is not index-safe.** Any new collection-group query needs its index declared by hand.

## Comments

### sookoonspace on 2026-08-22

## Verified in production — both triggers now run clean

Confirmed from Cloud Logging (the Firebase console, not `firebase functions:log` — see
the caveat at the bottom). Both scheduled triggers now complete instead of throwing.

### `onTaskDueScheduled` — 2026-08-22T18:28:10Z

```
httpRequest.status: 200        userAgent: Google-Cloud-Scheduler    latency: 0.141s
stdout: Task-due scan @ 2026-08-22T18:28:10.187Z: scanned=0 attempted=0 skipped=0
```

### `onDigestSummary` — 2026-08-22T17:58:05Z

```
httpRequest.status: 200        userAgent: Google-Cloud-Scheduler    latency: 3.125s
stdout: Digest sweep: 0 sent, 0 skipped, 0 muted
```

Both reach their end-of-function summary line. The `FAILED_PRECONDITION` is gone.

### The zero counts do not weaken this

Firestore raises `FAILED_PRECONDITION` at **query** time, before it evaluates how many
documents match — a missing index throws even when the result set would be empty.
Reaching the summary line at all is therefore the proof that the index exists and serves
the query. The zeros are just accurate: no task in dev has a `dueDate` inside the 24h
window, and no user has `notificationPrefs.dailyDigest` set.

### Index-only fix, confirmed

`firebase-functions-hash` is `a8e151c71a65b65bd2f03a3902bac358bfce4122` on both runs —
unchanged from the Wave 4 deploy — on revisions `ontaskduescheduled-00006-zav` and
`ondigestsummary-00004-quq`. Neither function was redeployed. The code was never wrong;
only the index was missing.

### Coverage: 2 of the 4 indexes are exercised, 2 are not

| Index | Exercised by | Status |
| --- | --- | --- |
| override `tasks.dueDate` | `onTaskDueScheduled` | ✅ verified |
| override `private.notificationPrefs.dailyDigest` | `onDigestSummary` (outer query) | ✅ verified |
| composite `tasks(assigneeId, status)` | `computeUserCounters` | ⚠️ not exercised |
| override `expenses.payerId` | `computeUserCounters` | ⚠️ not exercised |

The last two live **inside** `onDigestSummary`'s per-user loop, which the opt-in query
gates. With `0 sent, 0 skipped, 0 muted` there were no opt-in users, so that loop body
never ran and those two queries have still never executed against Firestore.

They are declared and deployed in all three projects, and they were added precisely
because the digest died on its first query before reaching them. To exercise them, set
`notificationPrefs.dailyDigest = true` on a user and wait for the next hourly tick — the
digest would then run `collectionGroup('tasks')` with `assigneeId == uid` +
`status != 'done'` and `collectionGroup('expenses')` with `payerId != uid`.

### Reminder on tooling

`firebase functions:log` did **not** show any of this. It returns an arbitrary, stale
window on this project (see #33) — a larger `-n` returns *older* entries, and `-n 400`
errors outright. Use the Cloud Logging console for anything time-sensitive.

### sookoonspace on 2026-08-22

## Follow-up: non-zero scan confirms the index returns rows

The earlier runs proved the query no longer *throws*. This proves it actually **returns
data** through the new index.

A probe task was created in `SmokeTest` — `Wave4-due-probe`, assigned, status `todo`,
`dueDate` = Aug 23 (inside the 24h window). The next scheduled tick:

```
Task-due scan @ 2026-08-22T18:58:05.775Z: scanned=1 attempted=13 skipped=0
```

`scanned=1` is the collection-group query on `tasks.dueDate` returning the probe row.
The whole path ran: index → query → row returned → `shouldSendReminder` passed →
`reminderSent` stamped → FCM fan-out attempted. `onTaskDueScheduled` is fully working.

Still on revision `ontaskduescheduled-00006-zav`, hash `a8e151c7…` — no redeploy.

### Side observation: `attempted=13` for a single assignee

`attempted` is the count of FCM registration tokens the push was sent to, and this task
has exactly one assignee. So that user's doc is carrying **13 tokens** — accumulated
across simulator reinstalls, devices, and browser sessions.

Not a fault in this fix, and not necessarily a bug: dead tokens are pruned on send
failure, so some of those may disappear on the next run. But if the count keeps climbing
instead of settling, token pruning is not keeping up, and every future push to this user
fans out 13x. Worth watching before V1 — cheap to check by re-reading `attempted` on the
next few ticks.

### Coverage now

| Index | Status |
| --- | --- |
| override `tasks.dueDate` | ✅ verified returning rows |
| override `private.notificationPrefs.dailyDigest` | ✅ verified (query runs, 0 opt-ins) |
| composite `tasks(assigneeId, status)` | ⚠️ still never executed |
| override `expenses.payerId` | ⚠️ still never executed |

The last two need a user with `notificationPrefs.dailyDigest = true` to make
`onDigestSummary` enter its per-user loop.

Note: `Wave4-due-probe` will now report `scanned=1 skipped=1` on every subsequent tick —
that is correct idempotent behaviour (`reminderSent: true` blocks a second ping), not a
regression.
