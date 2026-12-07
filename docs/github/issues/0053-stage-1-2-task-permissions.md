# Issue #53: Stage 1.2: Task permissions

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-04
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/53

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Make task edit permissions match between UI and rules, and keep `markTaskComplete` as the only completion path.

## Required context
- Approved with the Work Item proposal (2026-11-03): permissions that do not exist until #66 are treated as owner or admin until that cutover, then #66 moves the check to the named permission.
- Approved with the Work Item proposal (2026-11-03): migration maps creator to Owner, admins to Admin, and everyone else to Participant. Adding your own expense and creating tasks stay open to every member except Observer and Vendor, because no catalogue permission covers them and Req 34 preserves access.
- Follows Spec section 1.2: keeps working for current members, and a regression test is written first.
- `lib/app/features/tasks/domain/models/task.dart` (`canChangeStatus`), the tasks block in `firestore.rules`, `functions/src/events/markTaskComplete.ts`, and `test/robots/tasks_robot.dart`.

## Acceptance criteria
- [x] `tasks.manage` and a task's creator may edit it. An assignee may change only status and checklist. UI and rules match.
- [x] Clients cannot write `done`, `completedAt` or `completedBy` directly, so `markTaskComplete` stays the only path.
- [x] A second completion does not overwrite the first `completedBy`.
- [x] Any member may still create a task.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenario FND-05 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 26
- Requirements: 11
- Scenarios: FND-05

## Blocked by
- #48 Stage 1.1: Backend tests in CI and general acceptance suite
