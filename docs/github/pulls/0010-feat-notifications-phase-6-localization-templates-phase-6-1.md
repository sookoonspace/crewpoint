# Pull request #10: feat(notifications): Phase 6 localization templates + Phase 6.1 daily digest

- **State:** merged
- **Opened:** 2026-06-07 by sookoonspace
- **Closed:** 2026-06-07
- **Merged:** 2026-06-07
- **Branch:** `feat/push-notifications-v1`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/10

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary

Two adjacent V3.x chunks from `ai_specs/push-notifications-plan.md`:

| Phase | Goal |
|---|---|
| **6 — Localized templates** | Notification title + body emit in the recipient's preferred language; framework so future categories localize for free |
| **6.1 — Daily digest** | Opt-in morning summary (unread chat + pending tasks + open settlements) at 9:00 in the recipient's timezone |

## Phase 6 — Localized notification templates

- `functions/src/notifications/templates/en.json` — string templates for all 6 V2 categories (`chat_urgent` / `task_assigned` / `task_due` / `expense_added` / `settlement_disputed` / `member_joined`), each with `title` + `body`. `es` / `hi` / `fr` ship mechanically as follow-up commits once translators provide copy.
- `functions/src/notifications/templates.ts` — pure helpers: `loadTemplate(category, field, locale)` with exact → base-language → English fallback chain; `interpolate(template, placeholders)` with regex-based `{{key}}` substitution (no `eval`; unknown keys preserved to surface template bugs visibly).
- `tsconfig.json` — `resolveJsonModule: true` so the JSON registry imports inline (no FS read at request time).
- `NotificationPrefs.locale` (Dart) — BCP-47, nullable, sparse-persisted. `setLocale(String?)` action.
- `sendCategorizedPush` gains optional `templateKey` + `placeholders`; new `resolveNotificationText` pure helper resolves per-recipient. `TokenOwner` carries the recipient's locale so the per-message notification object varies (Phase 4's `sendEach` refactor already supports heterogeneous payloads).
- `onUrgentMessageCreated` migrated to `templateKey: 'chat_urgent'`. Literal title/body kept as back-compat fallback; other 5 CFs are mechanical follow-ups.

## Phase 6.1 — Daily digest CF + opt-in

- `NotificationPrefs.dailyDigest` (Dart) + `setDailyDigest(bool)` setter + UI toggle on `NotificationSettingsScreen` (gated on `pushEnabled`; appears below the quiet-hours block).
- New `digest` category in `sendPush.ts` — own Android channel (`crewpoint_digest`), iOS thread (`digest`), `dailyDigest` pref key, English template entry.
- `notification_channels.dart` declares the new `crewpoint_digest` channel (IMPORTANCE_DEFAULT).
- `functions/src/events/onDigestSummary.ts` — `onSchedule('every 60 minutes')`:
  - Collection-group scan on `private` for `notificationPrefs.dailyDigest == true`.
  - Per user: `isDigestHour({timezone, now, targetHour: 9})` gate (reuses Phase 5 `Intl.DateTimeFormat` pattern).
  - `computeUserCounters` aggregation: unread chat via `chatReads/{eventId}.lastReadAt` + per-event `messages` count queries; pending tasks via `collectionGroup('tasks').where(assigneeId, ==, uid).where(status, !=, 'done').count()`; open-settlement stub via `collectionGroup('expenses').where(payerId, !=, uid).count()`.
  - `shouldFireDigest` drops the push when all counters are zero (no "good morning, you have nothing" pings).
  - `buildDigestPlaceholders` emits raw counters + pre-formatted plural-correct `summary` line consumed by `templates/en.json[digest.body]` — locales don't re-implement English plural arithmetic.

## Testing

- **804 Flutter tests passing** (+13 net new across both phases): 6 `locale` + 7 `dailyDigest` model/UI tests.
- **154 Cloud Functions tests passing** (+27 net new): 11 templates + 4 `resolveNotificationText` + 12 digestSummary pure helpers.
- 1 pre-existing TableMigration analyzer warning unchanged.

## Manual prereqs / follow-ups (out of session scope)

- Enable Pub/Sub API in dev/stg/prod (same prereq as `onTaskDueScheduled` from earlier; second scheduled CF, no new infra).
- First deploy will surface the click-to-create URL for the composite `(assigneeId asc, status asc)` index on `collectionGroup('tasks')`.
- Mechanical follow-up: migrate the remaining 5 CFs (`onTaskAssigned`, `onTaskDueScheduled`, `onExpenseCreated`, `onSettlementDisputed`, `onMemberJoined`) to `templateKey`. `onUrgentMessageCreated` is the proof; the others are find/replace.
- Phase 6.2 (tracked in plan): web push (service worker + `kIsWeb` branch + token-schema migration).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
