# Pull request #37: fix(firestore): declare collection-group indexes for scheduled triggers

- **State:** merged
- **Opened:** 2026-08-21 by sookoonspace
- **Closed:** 2026-08-21
- **Merged:** 2026-08-21
- **Branch:** `fix/firestore-collection-group-indexes`
- **Labels:** bug, documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/37

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

`onTaskDueScheduled` and `onDigestSummary` have thrown FAILED_PRECONDITION on
every run in crewpoint-dev since at least 2026-07-20, so no due-date reminder
and no daily digest has ever been delivered. Fixes #36.

Collection-group queries are not served by the automatic single-field indexes,
which are COLLECTION scope only. `firestore.indexes.json` declared none of them
(`fieldOverrides` was empty), so `firebase deploy --only firestore:indexes` has
never had anything to create in any environment.

## Four indexes, not two

The issue reported two failures. Reading the queries turned up four, because
three of them live in `onDigestSummary` and only the first had ever executed —
the function died on it before reaching the rest. Fixing only the reported
indexes would have moved the failure rather than removed it.

| Query | Function | Index |
| --- | --- | --- |
| `tasks` / `dueDate` range | `onTaskDueScheduled` | override, COLLECTION_GROUP ASC |
| `private` / `notificationPrefs.dailyDigest` == | `onDigestSummary` | override, COLLECTION_GROUP ASC |
| `tasks` / `assigneeId` == + `status` != | `onDigestSummary` | composite, COLLECTION_GROUP |
| `expenses` / `payerId` != | `onDigestSummary` | override, COLLECTION_GROUP ASC |

## fieldOverrides replace, they do not merge

Each override carries the three default COLLECTION-scope entries (ASCENDING,
DESCENDING, CONTAINS) alongside the new COLLECTION_GROUP entry. An override
replaces the automatic index configuration for that field, so listing only the
COLLECTION_GROUP entry — as the issue's suggested snippet does — would have
silently deleted the collection-scope indexes for those fields.

## Deployed

`firebase deploy --only firestore:indexes --project crewpoint-dev` succeeded and
`firebase firestore:indexes` confirms all four are present.

crewpoint-stg and crewpoint-prod were checked and are both still missing all
four. They are NOT deployed here — that is a separate, deliberate call.

## Docs

`docs/cloud-functions-guide.md` gains a required-index table and a new step in
"Adding a New Function" covering the override-replacement trap. It also records
the reason this went unnoticed for a month: the Firestore emulator serves
collection-group queries without the index, so `npm test` is green against
queries that cannot run in production. Emulator-green is not index-safe.


---

## Verification status

- ✅ Indexes deployed to `crewpoint-dev`; `firebase firestore:indexes` confirms all four
- ⏳ End-to-end confirmation that the two triggers now succeed is **not yet done**

`firebase functions:log` cannot be trusted to show it. On this project it returns an
arbitrary, stale window — `-n 100` returned 15 lines spanning `10:43Z`–`12:28Z` while the
newest entries were hours later, and the same tool showed no entry at all for a
`markTaskComplete` invocation that demonstrably ran (see #33). Confirm instead via the
Firebase console: **Firestore → Indexes** (all four `Enabled`) and the function logs for
the next `onTaskDueScheduled` tick, which runs every 15 minutes.

Expected on success: the `FAILED_PRECONDITION` stops and a
`Task-due scan @ <iso>: attempted=… skipped=…` info line appears instead.

## Comments

### sookoonspace on 2026-08-21

## Update: indexes now deployed to all three environments

Superseding the "NOT deployed here" note in the PR body and commit message — stg and
prod were deployed after review, on request.

```
firebase deploy --only firestore:indexes --project crewpoint-stg    ✔ Deploy complete!
firebase deploy --only firestore:indexes --project crewpoint-prod   ✔ Deploy complete!
```

`firebase firestore:indexes` now returns an identical configuration for
**crewpoint-dev**, **crewpoint-stg** and **crewpoint-prod**:

| | dev | stg | prod |
| --- | :-: | :-: | :-: |
| composite `tasks` (assigneeId, status) `COLLECTION_GROUP` | ✅ | ✅ | ✅ |
| override `tasks.dueDate` → `COLLECTION_GROUP` ASC | ✅ | ✅ | ✅ |
| override `private.notificationPrefs.dailyDigest` → `COLLECTION_GROUP` ASC | ✅ | ✅ | ✅ |
| override `expenses.payerId` → `COLLECTION_GROUP` ASC | ✅ | ✅ | ✅ |

Each override came back carrying all four entries —
`(COLLECTION, ASCENDING)`, `(COLLECTION, DESCENDING)`, `(COLLECTION, CONTAINS)`,
`(COLLECTION_GROUP, ASCENDING)` — which confirms the automatic collection-scope indexes
were preserved rather than replaced. That was the specific risk called out above, and it
is now verified against the live projects, not just reasoned about.

Only indexes were deployed. `--only firestore:indexes` compiles `firestore.rules` as a
validity check but does not deploy them; no rules, functions or data were touched in any
environment.
