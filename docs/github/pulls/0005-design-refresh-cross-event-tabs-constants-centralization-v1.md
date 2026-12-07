# Pull request #5: Design refresh + cross-event tabs + constants centralization + v1 QA tester handoff guide

- **State:** closed
- **Opened:** 2026-05-13 by sookoonspace
- **Closed:** 2026-05-29
- **Branch:** `tasks-tab-empty-state`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/5

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Scope

This branch has accumulated **six sequential plans** since `main` was last cut. ~50 commits, ~190 files, +24k / -1k. Each plan is its own self-contained vertical slice, committed in phase order. Reviewer-friendly approach: read the spec/plan in `ai_specs/*-spec.md` + `*-plan.md` for any work stream you care about, then look at the corresponding commits.

**Specs / plans on this branch** (all green, all merged in execution order):
- `ai_specs/tasks-ux-overhaul-{spec,plan}.md` — forms primitives + Tasks list polish
- `ai_specs/empty-state-placeholder-{spec,plan}.md` — shared `EmptyStatePlaceholder` + cross-event MyTasks + Chat/Budget stubs
- `ai_specs/chat-budget-tabs-{spec,plan}.md` — cross-event Chat inbox + Budget ledger + Settle Up
- `ai_specs/screen-design-refresh-{spec,plan}.md` — cohesive design language across all 5 tab screens
- `ai_specs/constants-and-polish-{spec,plan}.md` — centralized icons/assets/sizes/strings + adaptive segmented pills + Card wraps + 320 px overflow audit
- `ai_specs/v1-qa-handoff-guide-{spec,plan}.md` — the v1 tester handoff guide deliverable in `docs/qa/`

## Summary

- **Five tab screens** (Home, Tasks, Chat, Budget, Profile) share a single visual design language: `ScreenHeader`, `SegmentedFilterBar`, `MoneyText`, status semantic tokens, `EmptyStatePlaceholder`, matched-shape skeletons.
- **Cross-event aggregation** for Tasks (`MyTasksScreen` via `myAssignedTasksProvider`), Chat (`ChatInboxScreen` via `globalInboxProvider` + per-user read tracking), and Budget (`BudgetLedgerScreen` via `globalBalanceLedgerProvider` + Settle Up deep links / fallback sheet).
- **Forms overhaul**: `AppFormSection`, `AppTextField`, `AppDropdown`, `AppCheckboxTile`, `AppRadioGroup`, `AppSwitchTile`, `AppCurrencyField`, `AppDateField`.
- **Constants centralization**: every `Icons.*` / `'assets/...'` / magic icon-size / user-facing English literal in the widget tree now routes through `AppIcons` / `AppAssets` / `AppSizes` / `AppStrings`.
- **Adaptive UI polish**: opt-in `equalWidth` on `SegmentedFilterBar`; chat/budget tiles wrapped in elevated `Card`s; 320 px overflow audit caught + fixed one real overflow.
- **v1 QA tester handoff guide**: `docs/qa/v1-tester-handoff-guide.md` — a 75+-test step-by-step guide covering every shipped surface, with role permission matrix, device coverage matrix, bug-report template, and 4 technical appendices.
- **Bottom nav rename**: `Dashboard` → `Home`.
- **Reactive Drift count stream**: `eventTaskCountsProvider(eventId)` powers the Dashboard `EventTile` progress rings.

## Work streams

### 1. Forms + Tasks UX overhaul (`tasks-ux-overhaul-*.md`)
- New form primitives under `lib/app/core/widgets/forms/`.
- `TasksFilterBar` (search + multi-select status chips + Mine/Overdue/HasBudget + sort + group toggle) on `EventTasksPage`.
- `TaskTile` enhancements: status chip cycle (todo → doing → done), checklist progress bar, overdue badge, priority pill.
- Three-section Create/Edit Task form + Duplicate flow.
- Drift v5→v6 migrations (priority + budgetEstimate columns).

### 2. EmptyStatePlaceholder + cross-event MyTasksScreen (`empty-state-placeholder-*.md`)
- `lib/app/core/widgets/empty_state_placeholder.dart`.
- `myAssignedTasksProvider(uid)` cross-event composition.
- `MyTasksScreen` at `/tasks` with adaptive empty states.

### 3. Cross-event Chat + Budget tabs (`chat-budget-tabs-*.md`)
- **Chat**: `globalInboxProvider`, per-user `chat_reads` table (Drift v6→v7), unread + urgent badge surfacing.
- **Budget**: `globalBalanceLedgerProvider` aggregates debts + recent expenses across events.
- **Settle Up**: `SettleUpController` picks the right payment-app deep link (Venmo + Cash App in v1) based on counterparty's `paymentMethod`; falls back to `SettleUpFallbackSheet` for Zelle/PayPal/Cash/Other/missing.

### 4. Screen design refresh (`screen-design-refresh-*.md`) — Phases 1–4
**Foundation (Phase 1)**: Design tokens (`statusTodoFg/Bg`, …, `moneyOwedToYouFg`, `moneyYouOweFg`), bumped `bodyMedium` 14→16, added `numberDisplay` (tabular figures). New core widgets: `ProgressRing`, `StatusBadge`, `TaskProgressSummary`, `SectionLabel`, `ScreenHeader`, `SegmentedFilterBar`, `EventTile`, `MoneyText`, `MyTasksFilter`, `StatTriplet`, `SettingsRow`, `ConversationTile`, `BalanceTile`, `skeletons.dart` (4 skeleton families). New Drift-backed `TasksDao.watchCountsByEventId` + `eventTaskCountsProvider`. Bottom nav `Dashboard` → `Home` rename.
**MyTasksScreen redesign (Phase 2)**: New filter model (`MyTasksSegment` All/Todo/Doing/Done + independent Overdue toggle), `TaskProgressSummary` strip, `MoneyText` retrofit on `TaskTile`.
**Chat + Budget + Profile refresh (Phase 3)**: `ConversationTile` replaces `InboxTile`; `BalanceTile` replaces `LedgerHeroStrip`; `StatTriplet` inserted into Profile; private `_SettingsTile` → public `SettingsRow`.
**Polish (Phase 4)**: Skeletons wired into all four tab loading branches; dark-mode parity smoke tests; WCAG 2.1 luminance calc proves every status foreground clears AA-Large (3.0:1) against cream; token audit.

### 5. Constants centralization + UI polish (`constants-and-polish-*.md`) — Phases 1–6
**Phase 1 — Foundation tokens**: `AppIcons` (91 distinct glyphs, normalised variants), `AppAssets` (6 Lottie paths + 2 legal markdown), `AppDurations` (forward-looking), `AppSizes` (icon scale + avatar radii + emoji scale).
**Phase 2 — Icon sweep**: All 172 `Icons.X` references across ~45 files routed through `AppIcons`. Test sweep updated 2 atomic finder regressions.
**Phase 3 — Asset path sweep**: 11 hardcoded asset paths in 9 files routed through `AppAssets`.
**Phase 4 — Duration + size sweep**: Icon sizes 14/16/20/24/64 → `AppSizes.iconXs/Sm/Md/Lg/Hero`; emoji sizes 32/28/22 → `AppSizes.emojiTile/emojiChat/emojiStat`; profile divider indent + progress-ring default routed.
**Phase 5 — Strings audit**: STRICT layer boundary (only `lib/app/features/**/presentation/` and `lib/app/core/widgets/`). Added `ProfileStrings` + `NavStrings` sub-objects (~28 keys) + ~33 keys across existing sub-objects. Zero data/domain/application/services touches.
**Phase 6 — UI fixes**: `SegmentedFilterBar` gains opt-in `equalWidth: bool` with `LayoutBuilder` + `TextPainter` fallback to scrolling layout. `ConversationTile` + `DebtTile` + `RecentExpenseTile` wrapped in elevated `Card`s. 320 px overflow audit caught + fixed an 11 px overflow in `ConversationTile`.

### 6. v1 QA tester handoff guide (`v1-qa-handoff-guide-*.md`) — Phases 1–7

`docs/qa/v1-tester-handoff-guide.md` — a 75+-test step-by-step guide for internal testers. Pure-docs deliverable; **zero Dart touch** across all 7 phases. Verified by stashing the working tree to confirm `flutter analyze` clean against the docs-only commits.

**§0–§14 + 4 appendices, ~3 hours per device end-to-end:**
- §0 Pre-flight + onboarding (5-page swipe, privacy opt-in, build-info verification)
- §1 Authentication (12 tests: Email signup + verify + 3 OAuth providers + popup-blocked + rate-limit + delete-account dialog)
- §2 Profile (8 tests: hero, Edit Profile with photo gallery/camera + payment, Privacy Dashboard, Notifications no-op, stats triplet)
- §3 Dashboard / Home (8 tests: greeting + edge cases including diacritics/emoji/empty names, Upcoming/Past equalWidth pill, Join Event sheet, empty + error states)
- §4 Event lifecycle (9 tests + **role-permission matrix** for owner/admin/member × 12 actions: Create, Edit, Archive, Leave, Delete, Members, Promote/Demote, regenerate code)
- §5 Tasks event-scoped (14 tests: Create + status cycle + duplicate + delete + checklist + 4-zone filter bar + sort + group + PDF export)
- §6 My Tasks cross-event (6 tests: scroll segmented filter, Overdue toggle, 3 adaptive empty states)
- §7 Chat event-scoped (5 tests: send + Critical Alert modal + Settlement dispute sheet)
- §7.5 Push notifications + deep-link (5 tests: permission grant + urgent push delivery ≤ 30 s + foreground banner suppression + tap-from-background + cold-start deep-link)
- §8 Chat inbox cross-event (8 tests: layout + Card wraps + unread 99+ cap + URGENT badge + "You: …" preview + timestamp ladder + tap-to-open + 2 empty paths)
- §9 Budget event-scoped (7 tests: Add/Edit/Delete expense + Donate toggle + receipt upload + Settle sheet with Venmo/Cash App/Copy)
- §10 Budget ledger cross-event (10 tests: BalanceTile + multi-currency disclaimer + "all settled" chip + DebtTile + 2 Settle Up deep-link paths + fallback sheet + contact-load-error + recent expenses + 2 empty paths)
- §11 Responsive shell (4 tests: bar ↔ rail breakpoint + scroll-position survives + rail sign-out)
- §12 Accessibility (3 tests: 200% Dynamic Type + VoiceOver/TalkBack + 320 px overflow audit)
- §13 Offline + sync (3 tests: "Will sync when online" badge + cold-start resume + network-failure catch-all)
- §14 Bug-report template (copy-pasteable + severity rubric)
- Appendix A — Reading device logs (iOS Console + Android `flutter logs` / `adb logcat *:E flutter:V` + Web DevTools + `developer.log` tag list)
- Appendix B — Firebase staging console (Auth / Firestore / Storage / Functions inspection table)
- Appendix C — Settle Up deep-link reference (Venmo native + HTTPS + Cash App universal + Zelle/PayPal/Cash fallback)
- Appendix D — Known v1 limitations (14 intentional gaps testers should NOT report as bugs)

Spec corrections caught during research and reflected in the guide:
- Edit Event is **owner + admin**, not owner-only (`event.isAdmin(uid)` gate).
- Archive Event sets `EventStatus.archived` but does NOT move the event to Past (Past is date-based; explicitly called out as a non-bug).
- Settle Up has deep-link support for **Venmo + Cash App ONLY** in v1; Zelle/PayPal/Cash/Other/null all use the manual fallback sheet.
- Create Event form has NO end-date field (end-date only available via Edit Event).
- Profile **Notifications** row is a deliberate no-op (`onTap: () {}`).
- App version footer renders as `CrewPoint v<version> (<build>)`, NOT `v1.0.0+1`.

## Testing

- **`flutter analyze`** — clean except for the pre-existing `TableMigration` experimental warning (not introduced by this branch).
- **`flutter test`** — **641 passing**.
- **`dart run custom_lint`** — no issues.
- Robot-driven journey tests cover every critical user flow.
- Drift migration tests for v5→v6 and v6→v7 (lossless idempotency).
- Accessibility: `TextScaler.linear(2.0)` smoke tests for every new core widget. Cream contrast verified with computed WCAG ratios.

## Manual test plan

For code changes: smoke the major flows on a single device (the design refresh + constants centralization + QA guide don't touch routing/auth, so existing manual flows from prior PRs still apply):

- [ ] Cold launch fresh user → Auth → sign up → **Home** tab
- [ ] Create an event with tasks of different statuses → Home tile shows live progress ring (`3/6` style)
- [ ] Bottom nav: **Home** label (renamed from Dashboard)
- [ ] **Tasks** tab — segmented `All / Todo / Doing / Done` + Overdue toggle
- [ ] **Chat** tab — elevated `ConversationTile` rows; unread + URGENT badges
- [ ] **Budget** tab — `BalanceTile` + `DebtTile` + Settle Up deep links
- [ ] **Profile** tab — gradient hero + `StatTriplet` (Events / Tasks / Owed) + version footer reading `CrewPoint v<v> (<b>)`
- [ ] Home Upcoming/Past pills fill width 50/50 (opt-in `equalWidth: true`)
- [ ] iPhone SE (320 px) — no overflow; URGENT chat row title ellipses cleanly
- [ ] iPad / Web ≥ 840 px — `NavigationRail` instead of bar
- [ ] Dynamic Type 200% — every tab usable
- [ ] Wireframe parity vs `docs/screen_wireframe/*.png`

For the QA guide deliverable:
- [ ] Open `docs/qa/v1-tester-handoff-guide.md` on GitHub — table of contents anchors resolve.
- [ ] **Self-test handoff:** hand the guide + a TestFlight invite + staging credentials to one person on the team who hasn't contributed to v1. They run §0 + §1 + one randomly-chosen other section. Patch any critical (step-blocking) questions; non-critical clarifications go to v1.1.
- [ ] **First dry-run** on iPhone phone width: time each section, update the `~Nmin` headers within ±50% of measured time.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Comments

### sookoonspace on 2026-05-29

Superseded by #6 (squash-merged into main on 2026-05-29). All commits on tasks-tab-empty-state now in main as 6ae2281.
