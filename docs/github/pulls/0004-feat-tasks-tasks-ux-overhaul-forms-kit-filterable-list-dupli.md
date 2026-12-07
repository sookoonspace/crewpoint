# Pull request #4: feat(tasks): Tasks UX overhaul — forms kit + filterable list + duplicate

- **State:** open
- **Opened:** 2026-05-12 by sookoonspace
- **Branch:** `task`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/4

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary

End-to-end overhaul of the Tasks feature plus a reusable form widget kit the rest of the app can adopt. Shipped in six vertical-slice phases (8 task-feature commits + spec/plan docs):

- **Forms kit (`lib/app/core/widgets/forms/`)** — `AppFormSection`, `AppTextField`, `AppDropdown<T>`, `AppRadioGroup<T>`, `AppSwitchTile`, `AppCheckboxTile`, `AppCurrencyField`, `AppDateField` (responsive — inline calendar on viewports ≥ `Breakpoints.compactMax`, modal otherwise). `CustomTextField` becomes a `@Deprecated` thin wrapper so **29 existing call sites compile unchanged**.
- **Tasks screen overhaul** — search bar, multi-select filter chips (Mine / Overdue / Has budget / per-status), sort menu, group toggle (Status / Assignee / Due-window). Per-filter empty state with `Clear filters`. All driven by a session-only `TasksFilter` value object + pure `applyTasksFilter` / `groupTasks` functions.
- **Pre-existing X/Y bug fix** — `TaskRepository.watchTasksByEventId` now joins checklist rows via the new `TaskChecklistItemsDao.itemsByTaskIds` (batched single SELECT) so `TaskModel.checklistItems` is populated in the list path. The new TaskTile progress bar finally has data.
- **TaskTile** — linear progress bar tied to checklist (`completed / total`, hidden when `status == done`), Overdue pill (via `clock.now()` + start-of-day), Priority pill (Low / Medium / High).
- **Create / Edit task forms** — three `AppFormSection`s (Details / Assignment / Timing & Budget) + new Priority radio (None / Low / Medium / High) wired to existing `TaskModel.priority`.
- **TaskDetailScreen** — standalone edit + delete icons replaced with a single `PopupMenuButton` overflow menu (Edit / Duplicate / Delete) with spec'd RBAC. Duplicate is visible to any viewer and spawns a copy with the current user as `createdBy`.
- **Duplicate flow** — `TaskModel.duplicate(currentUserId, checklist)` factory with grapheme-aware `" (copy)"` title truncation. `TaskRepository.createTaskWithChecklist` uses a Firestore `WriteBatch` so the parent task + every checklist child write atomically.

### Critical instructions honored

- **CI1 — zero edits to 29 `CustomTextField` callsites.** Wrapper class only; `flutter analyze` clean on every existing import.
- **CI2 — `AppDateField` uses `LayoutBuilder` + `Breakpoints.compactMax`**, not `kIsWeb`. Web at narrow widths still gets the modal.
- **CI3 — `clock.now()` for every overdue / due-window calc**. Tests use `withClock(Clock.fixed(...))` to freeze time deterministically.

## Changes

- 24 commits on `task` branch (spec, plan, 6 phase commits + supporting fixes); all incremental, each in a working state with green tests.
- Net: 8 form-kit widgets + 1 reused (`BudgetEstimateField`) + new `TasksFilter` value object + new `_DetailOverflowMenu` / `_GroupHeader` / `_ProgressBar` / `_Pill` widgets.
- Drift schema unchanged (Phase 3 just adds a new DAO method); `priority` was already on the model + database.
- New i18n strings routed through `TasksStrings` + `_EnglishTasksStrings` — no hardcoded literals in the new widgets.

## Testing

- 428 Flutter tests pass (was 354 before this branch), `flutter analyze` clean (only the pre-existing `TableMigration` experimental warning remains).
- New tests across the slice:
  - 5 form-kit widget tests (`AppFormSection`, `AppTextField`, `CustomTextField` wrapper regression).
  - 14 form-kit widget tests for the new selectors / date / radio / switch / checkbox / currency widgets (web + mobile date paths, locale-aware parser).
  - Pure-function tests (`applyTasksFilter` predicates + sort directions + `withClock` overdue cases, `groupTasks` bucketing) + `TaskModel.duplicate` grapheme-aware truncation with rocket-emoji boundary test.
  - Data-layer regression: `TaskRepository.watchTasksByEventId` now emits `TaskModel.checklistItems` populated; `createTaskWithChecklist` writes parent + N children atomically.
  - Widget tests for `TaskTile` progress bar gating + overdue pill under `withClock` + priority pill levels.
  - Widget tests for `TaskListScreen` filter propagation + empty-state branching + group headers.
  - Widget tests for `TasksFilterBar` chip taps + sort menu + group toggle + search emission.
  - Updated detail-screen tests against the new overflow menu (Edit / Duplicate / Delete visibility).
- Robot journey tests:
  - `tasks_filter_sort_group_journey_test` — `withClock(Clock.fixed(...))`, seeds 4 tasks varying statuses/dueDates/priorities, walks search → Overdue chip → sort by Priority → group by Assignee.
  - `duplicate_task_journey_test` — seeds a task + 3 checklist items, taps overflow → Duplicate, asserts the create form pre-fills with `(copy)` suffix, saves, then asserts Firestore has 2 task docs + the new task's checklist has all 3 items (texts preserved, fresh ids).
- Functions-side rules tests untouched; `npm --prefix functions test` not exercised by this branch.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
