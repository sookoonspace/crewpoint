# Pull request #119: docs(ops): add the permissions cutover runbook and rollback test

- **State:** merged
- **Opened:** 2026-11-06 by sookoonspace
- **Closed:** 2026-11-06
- **Merged:** 2026-11-06
- **Branch:** `feat/permissions-rollout`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/119

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #66 (Stage 1.4 cutover), part 3 of 3 for code. #66 stays open until the rollout runs on dev and stg and the result is logged, which waits for the owner's go-ahead and a confirmed backup.

## What
- **`docs/ops/permissions-cutover.md`**: the runbook, in the Spec's order:
  1. Confirm a fresh backup.
  2. Dry run, then the migration.
  3. Deploy functions, then rules and indexes.
  4. Release the app and raise `config/app.minVersion`.
  5. Run the verification script.
  6. Record the result in the log table.

  It also covers rollback before the arrays go, and states that prod is not touched until the lawyer approves.
- **Rollback test** (`functions/test/scripts/rollback.test.ts`):
  - The pre-cutover rules, saved as a fixture from `04a6725`, still give everyone the same access after the migration and later role changes. This works because the arrays stay in step.
  - A Co-owner, who is in `adminIds`, can still manage the event under the old rules, and a plain member still can't.
  - `getTestEnv` now takes an optional rules path for this.
- **`ai_specs/todo.md`**: removing the arrays is a separate later step, with prod. The entry lists everything that still reads them.
- **Function registry**: updated to name the permissions each callable checks.

## Tests
The rollback tests pass on the emulators. This PR changes no app or function code.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
