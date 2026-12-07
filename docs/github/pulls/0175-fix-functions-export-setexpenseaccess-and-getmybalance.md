# Pull request #175: fix(functions): export setExpenseAccess and getMyBalance

- **State:** merged
- **Opened:** 2026-11-17 by sookoonspace
- **Closed:** 2026-11-17
- **Merged:** 2026-11-17
- **Branch:** `fix/export-expense-access-callables`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/175

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Found while rolling Stage 1 out to dev for #94.

`setExpenseAccess` and `getMyBalance` (#72) were never exported from `functions/src/index.ts`, so `firebase deploy` never created them. In the app, saving "Who can see expenses" failed, and members who cannot read every expense got no balance.

- Exports both.
- `functions/test/appCallables.test.ts` scans `lib/` for `httpsCallable('…')` and `_call('…')` and fails if any of those names is not exported. Before the fix it failed on exactly these two.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
