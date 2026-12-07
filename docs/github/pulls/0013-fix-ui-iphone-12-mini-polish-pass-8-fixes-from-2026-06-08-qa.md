# Pull request #13: fix(ui): iPhone 12 mini polish pass — 8 fixes from 2026-06-08 QA

- **State:** merged
- **Opened:** 2026-06-11 by sookoonspace
- **Closed:** 2026-06-12
- **Merged:** 2026-06-12
- **Branch:** `fix/ui-polish-2026-06-08`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/13

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Closes `ai_specs/ui-fixes-2026-06-08-iphone12mini-plan.md` — eight fixes derived from the 36-screen iPhone 12 mini QA pass in `docs/ui_screenshots/iphone_12_mini_06_08_2026/`. Each phase is a separate commit; the plan file documents the per-phase scope adjustments where the implementation diverged from the original draft.

## Changes
- **Mute Event sheet** — dropped stale "critical opt-in" copy that contradicted current Option B suppression (Phase 1).
- **Tasks group-by SegmentedButton** — `Assignee` → `People`, `Due window` → `Due` so labels stop word-breaking at 375 px (Phase 2). Keys + enum values unchanged.
- **Multi-line Description fields** — removed centred `prefixIcon` on Create / Edit Task; the icon was orphaned below the hint (Phase 3).
- **Create / Edit Task scroll padding** — doubled bottom padding (`xl` → `xxxl`) so the CTA isn't flush with the persistent NavigationBar (Phase 4).
- **Chat + Budget detail AppBars** — both now surface `event.title` instead of generic `Chat` / `Budget`; opt-in via new `appBarTitle: String?` param so untouched callers stay back-compat (Phase 5).
- **Global Budget tab** — removed the duplicate `LedgerAllSettledChip`; hero `BalanceTile` is now the single "settled" indicator. Orphan widget + i18n string deleted (Phase 6).
- **Donated expenses** — new shared `DonatedPill` widget rendered on both the per-event and global Budget surfaces so donation-mode rows read differently from cost-shared ones (Phase 7).
- **Tasks empty state + shared CTA** — `Open Dashboard` → `Go to Home` to match the bottom-nav tab name (affects Chat, Budget, Tasks empty states). Tasks empty state now bypasses the generic Lottie and shows `AppIcons.navTasks` (Phase 8).
- **P2 backlog** — four deferred polish items recorded in `ai_specs/todo.md` (Phase 9).

## Testing
- [x] `flutter analyze` clean (sole pre-existing `experimental_member_use` warning).
- [x] `flutter test` — 810 / 810 passing. New widget tests for every behavior change (RED → GREEN cycle confirmed before each source edit).
- [ ] **User-side hardware verification (Phase 0 deferred item)** — run `flutter build ios --release --flavor stg`, install on iPhone 12 mini sim/device, confirm no DEBUG ribbon in the top-right before the TestFlight upload.
- [ ] Manual visual smoke on iPhone 12 mini for the changed surfaces: Mute sheet copy, Tasks group toggle, Create Task form bottom edge, per-event Chat + Budget titles, global Budget tab (no chip duplication), donation-mode expense rows, Tasks empty state (no assigned tasks → checklist icon + "Go to Home" CTA).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
