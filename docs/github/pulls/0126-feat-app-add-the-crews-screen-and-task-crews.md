# Pull request #126: feat(app): add the Crews screen and task crews

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/crews-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/126

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #68 (Stage 1.4 crews), part 2 of 2: the app. The backend went in with #125.

## What
- **Crews screen** (`crews`, opened from the members screen):
  - Lists crews with how many people are in each.
  - New crew, rename and delete, with delete asking first.
  - Tapping a crew picks who is in it.
  - Anyone with `members.manage` or `tasks.manage` can open it, and only `members.manage` can change it. A Crew lead sees it read-only.
  - States: loading, empty, error with retry, and no access.
  - The name dialog keeps the name if saving fails, and a retry saves the same crew.
  - The members list can only be closed through Cancel or Save, and Cancel asks first if anything changed.
- **Tasks:**
  - **Model:** an optional `crewId` on the task, in Firestore and the Drift mirror. Drift moves to v12, with a migration test.
  - **Forms:** create and edit show a crew picker only when the event has crews, or the task already has one. The crew changes only when someone picks a different one, so a crew that hasn't loaded yet is never cleared by mistake. Duplicating a task keeps its crew.
  - **List:** each tile shows the crew's name. A crew filter combines with the others, including overdue, and there's a "Crew" grouping with a "No crew" group.
  - **No crews:** with no crews, nothing about crews shows. A filter on a crew that gets deleted is dropped.
- **Member detail** shows the person's crews.
- **Words:** the event's own word for crew is used throughout.

## Acceptance
H-02 is added to the finished list, and its scenario row is updated. The gate passes locally with 24 finished scenarios.

## Tests
- **Journeys:**
  - `crews_journey_test.dart`: create a crew, put someone in it, rename it, then see it on Member detail.
  - `task_crews_journey_test.dart`: crews on tiles, the crew filter with overdue, grouping by crew, a new task with a crew, and nothing showing with no crews. Both run at 375 px width.
- **State tests** for the Crews screen in `role_screens_test.dart`.
- **Unit tests:** domain filter and grouping, plus a repository round-trip.
- `flutter analyze` and `custom_lint` are clean, and `flutter test` passes 1,145.

## Not deployed
The crew functions and rules from #125 aren't on dev yet. I'll ask before deploying.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
