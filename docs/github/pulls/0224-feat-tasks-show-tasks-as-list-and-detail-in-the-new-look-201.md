# Pull request #224: feat(tasks): show Tasks as list and detail in the new look (#201)

- **State:** merged
- **Opened:** 2026-11-19 by sookoonspace
- **Closed:** 2026-11-19
- **Merged:** 2026-11-19
- **Branch:** `feat/tasks-list-detail`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/224

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #201 (Spec #186).

## What changes
- **List and detail from 840 px:** `tasks/:taskId` shows the Tasks list with that task beside it and its row selected, through `CpListDetail`. The page comes from `taskPage` in the router, which the test harness shares. Nothing chosen shows "Select a task to see details". Below 840 px the task is a page of its own, and narrowing the window turns the panel into one.
- **Unsaved edits ask first:** Edit now opens in place, beside the list on a laptop. Choosing another task with unsaved edits, or with a typed but unadded checklist item, asks to keep editing or discard.
- **Filters survive choosing a task:** search, filters, sort, grouping and scroll position live in `tasksFilterProvider`.
- **Tasks in the new look:**
  - A progress card ("18 of 26 done", "2 overdue · 4 due this week").
  - Search, then filter pills: All, Mine, Overdue, Crew ⌄, Has budget and the statuses.
  - Grouping and a sort sheet.
  - Groups shown as cards with counts.
  - "+" moved into the top bar.
- **Task rows:**
  - A round status button, 48 px to tap.
  - Who and which crew in the subtitle.
  - Priority and checklist progress.
  - The budget figure.
  - Status chips: green done, amber due this week, red overdue, each with an icon. A quiet tag shows dates further off.
- **Detail:** status, assignee, due date, crew, priority and budget as rows; the description; the checklist in a card; and Edit, Duplicate and Delete in a sheet. Delete is confirmed with a `CpDialog`.
- **Forms:** Create and Edit share one `TaskForm` in the Person form's pattern: close, cards of fields, priority as choice pills, the assignee and crew as select fields, and save in a bottom bar. Leaving with changes asks first.
- **My tasks:** the same progress card, status pills, an Overdue pill with its count, and one card per event.
- **Other changes:**
  - Group headers and every message go through `context.strings`.
  - Six task files leave the guard test's not-yet-migrated list.
  - **Behaviour change:** the edit form can now clear the description, assignee and due date. Before, those clears were silently ignored.

## Differences from the mockup
- **Search:** it is a field above the filters, not a top-bar icon, so it stays visible, as on People.
- **Grouping and sort:** the mockup has neither. Both stay, as a segmented control and a sort button below the pills.
- **Group order:** the default grouping is still by status: To Do, In Progress, Done. The mockup's Overdue / This week order is the existing Due grouping. The Done group is not collapsed behind "Show 18".

## Tests
- `flutter analyze`, `dart run custom_lint`, the naming guardrail and `flutter test` (1,758 tests) pass.
- **New journey:** `test/journeys/tasks_list_detail_journey_test.dart` covers:
  - the prompt when nothing is chosen
  - a shared link opening with that task selected
  - choosing rows
  - unsaved edits asking first (keep, then discard)
  - the filters surviving a choice
  - the phone full page
  - narrowing to a full page
- **New unit tests:** `taskDueState`, `taskProgress` and group labels.
- **Updated tests,** only where a widget changed:
  - the stripe checks became status-button and chip checks
  - the assignee value is read from the select field
  - the date field key changed
  - the My tasks summary text and empty-state keys changed
  - the crew pill test scrolls it into view
- I checked the screens as rendered images: phone in light and dark, the laptop split, edit beside the list, and 320 px at 200% text. At large text, chips move under the title and grouping becomes wrapping pills.
- No golden changes and no deploy.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
