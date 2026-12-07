# Issue #71: Stage 1.5: Move budgetEstimate and payment handles

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-08
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/71

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Move `budgetEstimate` to a permission-gated document, and limit payment handles to people who share an event, without breaking names.

## Required context
- Firestore rules cannot hide single fields (Technical Decision 4).
- `lib/app/features/profile/data/firestore_user_repository.dart`, `lib/app/core/providers.dart` (`usersByIdProvider`), `lib/app/features/budget/presentation/widgets/settle_sheet.dart`, and the users block in `firestore.rules`.

## Acceptance criteria
- [x] `budgetEstimate` moves off tasks to a document that needs `budget.read`.
- [x] Existing values are migrated by the script from #65, which stays idempotent.
- [x] Tasks show it only to those with permission.
- [x] Payment handles move out of the public profile, and are visible only to people who share an event with that person, through a callable or a per-event projection.
- [x] Removing the broad read on `users/{uid}` does not break names in chat, tasks and budget.
- [x] Pay links still work for people who share an event.
- [x] The role matrix covers the new paths.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenario H-05 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- Requirements: 36-37
- Technical Decisions: 4
- Scenarios: H-05

## Blocked by
- #66 Stage 1.4: Cutover to permissions

## Comments

### sookoonspace on 2026-11-08

Done in #131 (server) and #132 (app).

- Task budget figures moved to `taskBudgets/{taskId}`, which needs `budget.read` to read and `budget.edit` to set. The migration moves existing figures, and running it again changes nothing.
- Payment handles now use a per-event projection, `events/{id}/profiles/{uid}`, kept in step by `onMemberProfileSync` and `onUserProfileSync`. `users/{uid}` is readable only by its owner.
- People who leave keep their name in the event without their handles, so chat, tasks and budget still show who it was.
- **H-05:** the budget-figure and handle checks pass. The two expense checks ("committee member cannot read vendor amounts" and "volunteer cannot read money") depend on #72's expense access setting, so H-05 is not added to the finished list until #72 and #73 are done.
- **Not deployed.** Before the rules reach dev, the migration has to run again there, because dev was migrated before this change.
