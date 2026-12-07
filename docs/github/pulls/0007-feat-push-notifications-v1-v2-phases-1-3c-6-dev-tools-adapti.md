# Pull request #7: feat: Push notifications V1+V2 (Phases 1–3c.6) + dev tools + adaptive launcher icons

- **State:** merged
- **Opened:** 2026-06-03 by sookoonspace
- **Closed:** 2026-06-07
- **Merged:** 2026-06-07
- **Branch:** `feat/push-notifications-v1`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/7

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary

End-to-end push notification catalog (V1 urgent chat through V2 task-due reminders + iOS interactive actions), plus the dev-tools console, per-flavor app names + adaptive launcher icons.

The branch ships the full spec from \`ai_specs/push-notifications-plan.md\` Phases 1, 2, 3a, 3b, 3b.1, 3b.2, 3c.1, 3c.2, 3c.3, 3c.4, 3c.5, 3c.6 — six categories live end-to-end across Android + iOS clients and 6 Cloud Functions.

## Push notification catalog (CF + client coverage)

| Category | Trigger CF | Android channel | iOS thread | iOS action |
|---|---|---|---|---|
| \`chat_urgent\` | \`onUrgentMessageCreated\` | \`crewpoint_chat_urgent\` (high) | chat | — |
| \`task_assigned\` | \`onTaskAssigned\` | \`crewpoint_tasks\` | tasks | \`MARK_DONE\` |
| \`task_due\` | \`onTaskDueScheduled\` (Pub/Sub, every 15m) | \`crewpoint_tasks\` | tasks | \`MARK_DONE\` |
| \`expense_added\` | \`onExpenseCreated\` | \`crewpoint_payments\` | payments | \`VIEW_EXPENSE\` |
| \`settlement_disputed\` | \`onSettlementDisputed\` | \`crewpoint_payments\` | payments | \`VIEW_EXPENSE\` |
| \`member_joined\` | \`onMemberJoined\` | \`crewpoint_events\` | events | — |

All six gated by per-recipient \`NotificationPrefs\` (pushEnabled master + \`urgentChat\` / \`taskUpdates\` / \`payments\` / \`eventUpdates\`); enforced server-side in \`sendCategorizedPush\`.

## Client highlights

- **\`FcmService.attach()\`** — full lifecycle on Authenticated transition. After auth, re-triggers \`UIApplication.registerForRemoteNotifications()\` via a \`crewpoint/apns\` MethodChannel because \`firebase_messaging\` only fires that call once at app launch (when permission is still \`notDetermined\` for auth-gated apps — silently no-ops at the OS level). Refresh listener wired *before* the initial token fetch so late-arriving tokens still land.
- **Notification channels** — five Android channels declared at attach via a Kotlin MethodChannel + per-OEM badge permissions in the manifest.
- **Bottom-nav badges** — \`UnreadBadgeCounts\` aggregates tasks / chat / budget unread streams; bottom nav Material 3 \`Badge\` clamps at 99+.
- **OS app-icon badge** — \`AppBadgeService\` mirrors \`unreadBadgeProvider.total\` via \`app_badge_plus 1.2.10\`; re-applies on \`AppLifecycleState.resumed\` for Samsung One UI edge cases.
- **iOS action buttons** — \`UNNotificationCategory\` registered in AppDelegate; tapping \`MARK_DONE\` / \`VIEW_EXPENSE\` forwards over \`crewpoint/notification_actions\` MethodChannel to \`FcmHandler.handleAction\`, which dispatches \`markTaskComplete\` (fire-and-forget) for \`mark_done\`.
- **Dev tools console** at \`/profile/dev-tools\` (\`AppFlavor.dev\` only) — surfaces live FCM auth status / APNs token / FCM token / Firestore \`fcmTokens\` array; includes a Force Re-Attach button.

## Bonus surface

- **Adaptive launcher icons** for Android 8+ with charcoal (\`#2D3436\`) background. Per-flavor source assets: \`launcher_icon_dev\` / \`launcher_icon_stg\` / \`launcher_icon\` → \`android/app/src/{dev,stg,main}/res/\`. Generated via \`flutter_launcher_icons-{main,dev,stg}.yaml\`.
- **Per-flavor app display name** — Android \`@string/app_name\` (from \`build.gradle.kts\` \`resValue\`) + iOS Info.plist now references \`$(PRODUCT_NAME)\` from xcconfig. Home screen labels: \"CrewPoint Dev\" / \"CrewPoint Stg\" / \"CrewPoint\".

## Files

- \`functions/src/notifications/sendPush.ts\` — central \`sendCategorizedPush\` helper (category routing table, per-recipient pref gate, batched fan-out, dead-token pruning).
- \`functions/src/events/onTaskAssigned.ts\`, \`onExpenseCreated.ts\`, \`onSettlementDisputed.ts\`, \`onMemberJoined.ts\`, \`onTaskDueScheduled.ts\` — Firestore + Pub/Sub triggers.
- \`lib/app/core/services/fcm_service.dart\`, \`fcm_gateway.dart\`, \`fcm_handler.dart\`, \`fcm_handler_bootstrap.dart\`, \`notification_channels.dart\`, \`app_badge_service.dart\` — full client stack.
- \`lib/app/features/dashboard/application/unread_badge_provider.dart\` — bottom-nav + OS badge aggregator.
- \`lib/app/features/profile/{domain,application,presentation}/\` — \`NotificationPrefs\` model + provider + settings screen.
- \`lib/app/features/dev/presentation/dev_tools_screen.dart\` — diagnostic console.
- \`ios/Runner/AppDelegate.swift\` — \`UNNotificationCategory\` registration, action MethodChannel, APNs control MethodChannel.
- \`android/app/src/main/kotlin/.../MainActivity.kt\` — channel-registration MethodChannel.

## Testing

- 719 Flutter tests pass.
- 103 Cloud Functions tests pass.
- 1 pre-existing analyzer warning (unrelated \`TableMigration\` experimental usage).
- Real-device verified end-to-end on iPhone + Pixel emulator: APNs/FCM registration → token written to Firestore → all 6 categories deliverable (manual smoke checklist in \`docs/qa/push-notifications-testing-guide.md\`).

## Manual prereqs already done

- ✅ APNs auth keys created (one sandbox for dev/stg, one production for prod) and uploaded to all three Firebase projects per \`docs/apns-auth-key-setup.md\`.
- ✅ Pub/Sub API enabled in each GCP project per \`docs/gcp_budget_settings.md\`.
- ✅ Firestore composite index for \`onTaskDueScheduled\` (\`collectionGroup tasks, dueDate asc\`) auto-created via the deploy URL.
- ✅ \`firestore.rules\` deployed (includes the new \`chatReads\` self-only rule).

## Out of scope / follow-ups

- Cloud Functions emulator tests for the trigger CFs (\`onUrgentMessageCreated\`, \`onTaskAssigned\`, etc.) — current CF tests cover only callables. Tracked in plan Phase 2's note about CF test mocking.
- iOS per-flavor app icon catalogs (xcconfig swap of \`AppIcon.appiconset\`).
- Robot harness journey tests for each push category (gated on the harness work in \`todo.md:40\`).
- The \`auth.brand\` SVG load failure visible in Android logs (unrelated; pre-existing).
- App Check provider — never installed; not blocking but worth adding.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Comments

### sookoonspace on 2026-06-07

## Addendum (2026-06-06): iPhone 12 mini UI fixes + iOS flavor regression repair

Pushed on top of the original push-notifications scope, all driven by reporter screenshots in `docs/ui_screenshots/06_06_2026_screenshots_issues/` and on-device QA.

**UI fixes** (see `ai_specs/ui-fixes-2026-06-06-iphone12mini.md` + `-plan.md`):
- Budget hero amount: `FittedBox(scaleDown)` keeps `$99,999.99` on one line at 320 px.
- UID-leak repair: `DebtRow.counterpartyName`, `RecentExpenseRow.payerName`, `InboxRow.lastSenderName` resolved at provider boundary via `usersByIdProvider`; tile renders display name with `?` avatar for removed members. Widget keys stay UID-keyed.
- Chat-bubble dark-mode contrast: hard-coded `AppColors.lightGrey` → `Theme.of(context).colorScheme.surfaceContainerHighest`; settlement + high-priority branches also gain dark-mode swap.
- Join Event sheet TextField: drops hard-coded fill/border overrides so `inputDecorationTheme` provides them; hint color → `onSurfaceVariant`.
- Added `test/app/core/_helpers/wcag_contrast.dart` (relativeLuminance + contrastRatio + `expectAaContrast` matcher) — bubble and Join Event tests assert ≥ 4.5 : 1 under both `AppTheme.light()` and `AppTheme.dark()`.

**iOS flavor regression repair** (surfaced during on-device QA):
- App name showed as "Runner" — `PRODUCT_NAME = "$(TARGET_NAME)"` hard-coded in pbxproj per-flavor `buildSettings` was overriding the xcconfig. Removed from 9 per-flavor Runner configs.
- Missing DEV/STG icon badge — restored per-flavor `AppIcon-{dev,stg,main}.appiconset` catalogs (flutter_launcher_icons 0.14+ auto-names the iconset from the yaml suffix), aligned `ios/{dev,stg,prod}.xcconfig`'s `ASSETCATALOG_COMPILER_APPICON_NAME`, added `scripts/generate_ios_per_flavor_icons.sh` wrapper.

**Tests**: 743 passing (up from 719), 1 pre-existing analyzer warning unchanged.
