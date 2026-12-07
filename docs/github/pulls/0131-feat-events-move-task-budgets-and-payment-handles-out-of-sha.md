# Pull request #131: feat(events): move task budgets and payment handles out of shared reads

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/money-privacy-backend`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/131

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #71 (server side). The app side follows in a second PR.

## What changes
- **Task budget figures (Req 36):** they now live in `events/{id}/taskBudgets/{taskId}` (`estimate`). Reading needs `budget.read`, and setting or clearing needs `budget.edit`. Tasks can no longer carry a figure. Older apps that send an empty `budgetEstimate: null` can still save tasks.
- **Names and payment handles (Req 37):**
  - `users/{uid}` is now readable only by its owner.
  - Names, photos and handles are copied into `events/{id}/profiles/{uid}`, which anyone in that event can read.
  - `onMemberProfileSync` writes the profile when someone joins. When someone leaves, it removes their handles and keeps their name, so older messages still show who wrote them.
  - `onUserProfileSync` copies profile edits to every event the person is still in.
  - `deleteUserAccount` removes every profile of the person. This needs a new `profiles.uid` collection-group index.
- **Migration (`migrateToMembers.ts`):** moves existing figures to `taskBudgets` and fills `profiles`. People who left but still appear on messages, expenses or tasks get their name only. Running it again changes nothing. A project migrated before this change needs one more run (noted in the runbook).
- **Role matrix:** new rows for `taskBudgets` (read and write) and for profiles versus `users/{uid}`, for every preset.

## Not deployed
Deploying these rules before the app PR would blank names in the current app. Both go to dev together, after asking.

## Tests
- `npm run build` passes.
- `npm test`: 807 passed.
- H-05 acceptance: the budget and handle checks now pass. The two expense checks are still red and are planned for #72.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
