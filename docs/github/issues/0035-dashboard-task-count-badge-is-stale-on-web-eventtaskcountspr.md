# Issue #35: Dashboard task-count badge is stale on web (eventTaskCountsProvider has no kIsWeb fork)

- **State:** closed
- **Opened:** 2026-08-18 by sookoonspace
- **Closed:** 2026-08-21
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/issues/35

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

On web, the dashboard event card's task-count badge does not update when a task is completed. It keeps reading `0/1` while the task list — on the same screen, same session — correctly shows the task as **Done**.

Found during the Wave 4 web smoke (#21 / PR #33). **Not a Wave 4 regression** — that commit touched only `functions/`, `docs/`, and `README.md`.

## Cause

`lib/app/features/tasks/application/event_task_counts_provider.dart:14-21` reads Drift and only Drift:

```dart
final eventTaskCountsProvider =
    StreamProvider.family<({int todo, int doing, int done}), String>((
      ref,
      eventId,
    ) {
      final dao = TasksDao(ref.watch(databaseProvider));
      return dao.watchCountsByEventId(eventId);
    });
```

There is no `kIsWeb` fork to the raw Firestore stream, which every other mirrored stream in the codebase has. CLAUDE.md states the rule directly:

> **`kIsWeb` forks to the raw Firestore stream** — Drift on web is Wasm/in-memory, so mirroring buys nothing there. Any new mirrored stream needs the same fork.

The completion path makes the gap visible. `TaskRepository.updateStatus` (`task_repository.dart:415-425`) routes the `done` transition through the **`markTaskComplete` callable** rather than a client write:

```dart
if (newStatus == TaskStatus.done) {
  await _markTaskComplete(eventId: eventId, taskId: taskId);
} else {
  await _tasksRef(eventId).doc(taskId).update({...});
}
```

So completion is stamped server-side. On web nothing mirrors that back into Drift, and the badge keeps serving the pre-completion counts. Non-`done` transitions write through the client and are less affected.

## Reproduce

1. Run the app on **web** (`flutter run -d chrome ... --dart-define=FLAVOR=dev`).
2. Create an event, then create one task in it.
3. Toggle the task through to **Done**.
4. Return to the dashboard.

**Expected:** the event card badge reads `1/1`.
**Actual:** it reads `0/1`, and survives a full page reload. Opening the event's task list shows the task correctly grouped under **Done** — the Firestore state is right; only the badge is wrong.

## Why this one matters more than it looks

The badge is the surface a tester is most likely to check when verifying that a callable worked. During the Wave 4 smoke it read `0/1` immediately after a **successful** `markTaskComplete`, which read as a deploy regression until the task list and a hard reload proved the write had landed. A stale indicator that specifically misreports server-side writes is a false-alarm generator for exactly the kind of verification the deploy gate depends on.

## Suggested fix

Give the provider the same `kIsWeb` fork the repositories use — on web, derive the counts from the Firestore task stream instead of the Drift DAO. Worth a sweep for any other Drift-only provider missing the fork while in there.
