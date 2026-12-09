# Pull request #347: feat(money): add payment status and balance rules with shared cases

- **State:** merged
- **Opened:** 2026-12-09 by sookoonspace
- **Closed:** 2026-12-09
- **Merged:** 2026-12-09
- **Branch:** `feat/money-state-rules`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/347

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #327 (first of several PRs).

- `functions/src/money/state.ts` and `lib/app/features/money/domain/money_state.dart`: fee-first allocation (Req 30), balance due, Amount to pay (Req 29a), outstanding, Refund due (Req 9), the status order of Req 2, and whether a group is reminded (No fee, Pending and pay at check-in never are).
- Both run `functions/test/fixtures/money_state_cases.json`.
- `tallyShare`: what one registration adds to the event's money totals; the summary line's example adds up.
- Mirrors GitHub for #326's close and PR #346.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
