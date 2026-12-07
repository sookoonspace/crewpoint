# Pull request #154: feat(events): count people per event and session into a stats document

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/counts-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/154

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Server half of #83 (Stage 1.7: Counts).

- **`counts/stats.ts`** (pure): active people by category and by every single-choice, multi-choice and yes/no field (group fields by the group's answer; unanswered under `_none`), plus groups with anyone active; each session counted with the shared `attends()` from #82.
- **Private fields are counted** (owner's decision, 2026-11-11): totals only, in `events/{id}/stats/current`, which rules let only `counts.read` read and nobody write.
- **Batched recalculation** (owner's decision): `onCountsInputWritten` (participants, groups, sessions, fields), `onCountsPrivateWritten` and `onCountsSettingsChanged` (policy or categories) queue the event in `countsQueue/{eventId}` (no client access). `onCountsScheduled` counts each queued event once every 5 minutes, keeping it queued if it changed meanwhile. `recalculateCounts` (callable, `counts.read`) counts now.
- Registry rows added to `docs/cloud-functions-guide.md`.

**Acceptance (Req 52a):** `functions/test_acceptance/counts.test.ts` imports F1–F8 from the convention fixture, cancels F8 through re-import, sets stays, opt-outs and sign-ups, and checks §4: 7 groups, 16 adults, 10 children, 26 people; 18/2/6 by diet; 7 kids activity sign-ups; T-shirt sizes summing to 26; and the full M1–M8 per-meal table by diet (B-04, B-05).

Tests: 5 count logic, 5 recalculation/queue/callable, 2 rules, 5 acceptance. `npm run build` and `npm test` pass (1,102).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
