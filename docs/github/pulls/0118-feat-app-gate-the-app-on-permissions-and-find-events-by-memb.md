# Pull request #118: feat(app): gate the app on permissions and find events by membership

- **State:** merged
- **Opened:** 2026-11-06 by sookoonspace
- **Closed:** 2026-11-06
- **Merged:** 2026-11-06
- **Branch:** `feat/permissions-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/118

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #66 (Stage 1.4 cutover), part 2 of 3: the app. Part 3, the rollout runbook, the rollback test and the docs, closes #66.

Nothing is deployed. This app needs the #117 rules and the migration in place before it can find any events on a real project.

## What
- **"My events"** reads my member documents with a collection-group query, then each event document. Each `EventModel` carries `viewerId`, `myRoleIds` and `myPermissions`, which the Drift mirror keeps (schema v11, with a migration and its test).
- **Gating** reads `event.can(uid, permission)`, so a role change updates open screens straight away:

| Screen | Permission |
|---|---|
| Settings, edit, publish, archive | `event.manage` |
| Delete event | `event.transfer` |
| Add member, remove | `members.manage` (+ `roles.manage` to remove a manager) |
| Promote / demote | `roles.manage` |
| Edit any task, change any task's status | `tasks.manage` |
| Urgent message | `chat.urgent` |
| Send chat | `chat.send`, so Observer and Vendor read only |
| Edit others' expenses, settle for someone who left | `money.record` |
| Create task, add expense | anyone but Observer and Vendor |

- **Members screen**: shows each person's roles from the event's member documents.
- **Lost access**: if an open event disappears, for example because the person was removed, the app says "You no longer have access to …" and returns to the event list.
- **Permission errors**: a permission-denied response, from a callable or a rule, shows "You don't have permission to do that. Your role in this event may have changed." It is always logged. The four screens that showed `Error: $e` now show a plain message.

## Older tests and the fake Firestore
- **Fake limitation:** `fake_cloud_firestore` sends collection-group results only once, never again on later writes. I checked this directly; real Firestore does send updates.
- **Fix:** the repository takes an optional `MembershipsSource`. The app leaves it null, and test harnesses use `fakeMemberships`, which reads the `events` collection that the fake does update.
- **Old-shape events:** in tests, events with no member document map from their arrays, as the migration does.
- **Live repository tests:** role changes, losing access and joining go through the seam.
- **Callable-driven journeys:** `fakeCreateEventCall` writes the owner's member document, as the server does.

## Tests
- **Written before the code:**
  - The model's permission checks.
  - The repository's "My events" tests.
  - The v11 migration test.
  - The lost-access guard test.
  - The error message tests.
- **Changed to match:** the task and member-removal predicates and their tests, which now take the permission rather than owner or admin.
- **Results:**
  - `flutter analyze` and `custom_lint` are clean.
  - `flutter test`: 1,088 passed, 4 skipped.
  - App acceptance: 239 passed. Six planned gaps fail (A-03, J-09, K-03, U-03, S-07, S-02), and none of them is on the finished list.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
