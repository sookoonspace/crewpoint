# Pull request #14: fix(ui): iPhone 12 mini polish — 8 fixes from 2026-06-11 QA

- **State:** merged
- **Opened:** 2026-06-11 by sookoonspace
- **Closed:** 2026-06-12
- **Merged:** 2026-06-12
- **Branch:** `fix/ui-polish-2026-06-11`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/14

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary

Closes `ai_specs/ui-fixes-2026-06-11-iphone12mini-plan.md` — eight fixes (5 reported + 3 bonus) derived from the 2026-06-11 iPhone 12 mini QA pass in `docs/ui_screenshots/iphone12mini_06_11_2026/`.

**Stacked on PR #13** (`fix/ui-polish-2026-06-08`). GitHub will auto-update the base to `main` once that PR merges. To review just this round's changes, the stacked base keeps the diff focused on the 9 commits added on top.

## Changes

- **Date-format consolidation** (Phase 1) — new `lib/app/core/format/event_date_range.dart` helper. Home tile + per-event hero now render the same shape (`MMM d – MMM d`; year appended only when needed).
- **Home Upcoming/Past pill centring** (Phase 2) — `_Pill` Container gains `alignment: Alignment.center`; labels stop drifting left.
- **Admin "Edit Event" body tile** (Phase 3) — discoverable admin-gated `_QuickLinkCard` above `Invite Members`, navigates to the existing edit route.
- **BalanceTile divider stretch** (Phase 4) — `IntrinsicHeight` + `VerticalDivider`; divider now spans label + amount, not just the label.
- **Per-event Budget polish** (Phase 5) — AppBar title goes 2-line with `toolbarHeight: kToolbarHeight + 16`; ListView gets 88-px bottom padding so the trailing expense row's 3-dot menu clears the FAB.
- **Chat AppBar mirror** (Phase 6) — same 2-line title shape as Budget detail.
- **ReservedCheckmarkChip + Tasks predicate chips** (Phase 7) — new shared widget with 22-px reserved ✓ slot via `Visibility(maintainSize)`; six Material `FilterChip` calls swapped with keys preserved.
- **SegmentedButton width-locking** (Phase 8) — `showSelectedIcon: false` + a private `_GroupSegmentLabel` widget renders our own reserved-✓ slot. Status/People/Due segments stay equal-width across selection; connected-pill visual preserved.
- **Per-event Tasks empty-state Lottie bypass** (Phase 9, bonus B1) — both `EmptyStatePlaceholder` call-sites in `task_list_screen.dart` now use `lottieAsset: null` + `iconFallback: AppIcons.navTasks`. Mirrors Phase 8 of the 2026-06-08 plan for the global tab.

## Testing

- [x] `flutter analyze` clean (sole pre-existing `experimental_member_use` warning).
- [x] `flutter test` — 832 / 832 passing. 18 new tests across 6 new/extended test files (date-range helper, SegmentedFilterBar centring, admin edit tile, BalanceTile divider, Budget AppBar + FAB clearance, Chat AppBar, ReservedCheckmarkChip contract, group-by width parity, task-list empty-state icon).
- [x] Journey tests preserved unchanged — keys (`tasks.list.filterChip.*`, `tasks.list.groupToggle.*`, `eventDashboard.editEvent.tile`, `balance.tile.divider`) all stable across the chip + segment swaps.
- [ ] **Manual visual smoke on iPhone 12 mini sim before TestFlight**: Upcoming/Past pills centred; admin sees Edit Event tile + tap opens form; BalanceTile divider runs full-height; Budget AppBar shows 2-line title without clipping; last expense row's 3-dot clears FAB; Tasks chips + group toggle stay equal-width; per-event Tasks empty state shows the checklist icon (not the tent Lottie).

## Approach pivots from the spec (documented in the plan)

- **Phase 5 FAB clearance** — switched the spatial scroll-to-end assertion to a structural `ListView.padding.bottom >= 88` check because the iOS-target default bouncing scroll physics overshoots `maxScrollExtent` then bounces back ~80 px short of true end, producing false negatives.
- **Phase 8 SegmentedButton** — the spec's `SizedBox(widest + 22)` alone wasn't enough; Material's `showSelectedIcon: true` allocates the ✓ slot *outside* the label widget. Switched to `showSelectedIcon: false` + own reserved-slot widget (same pattern as `ReservedCheckmarkChip` from Phase 7). Material's connected-pill visual is preserved.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
