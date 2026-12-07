# Pull request #104: fix(tasks): align task permissions between UI and rules

- **State:** merged
- **Opened:** 2026-11-04 by sookoonspace
- **Closed:** 2026-11-04
- **Merged:** 2026-11-04
- **Branch:** `fix/task-permissions`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/104

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Implements #53, part of Stage 1 (#44). Finishes FND-05.

- **Editing:** owners, admins and a task's creator may edit it. An assignee may change only status and tick checklist items. The UI and rules now agree, including the creator, whom the rules used to refuse.
- **Completion:** clients cannot write `done`, `completedAt` or `completedBy`, so `markTaskComplete` is the only way to finish a task. A second completion changes nothing, so the first `completedBy` stands.
- **Creating:** any member may still create a task, but it cannot start finished.

## Decisions worth a look
- **Reopening stays possible:** moving a finished task back clears who completed it, and completing it again counts as a new completion.
- **Creators can complete tasks:** `markTaskComplete` now allows the creator, since creators may edit a task. They must still be members.

## Test plan
- [x] `flutter analyze` and `dart run custom_lint`: no issues
- [x] `flutter test`: 910 passed, 4 skipped
- [x] `npm run build` and `npm test`: 302 passed. 17 of the new tests failed first against the old rules and callable
- [x] Gate: FND-01 to FND-05, GE-05, H-07 and N-00 are green

**Deploy note:** the rules and `markTaskComplete` must be deployed together with the app. This PR deploys nothing.

Closes #53

🤖 Generated with [Claude Code](https://claude.com/claude-code)
