# Pull request #179: test(acceptance): finish S-01, Z-01 and PA-05

- **State:** merged
- **Opened:** 2026-11-17 by sookoonspace
- **Closed:** 2026-11-17
- **Merged:** 2026-11-17
- **Branch:** `test/finish-s01-z01-pa05`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/179

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #95 (Stage 1 exit).

- **S-01:** the invite test searched `generateInviteCode.ts` for a fixed `EXPIRY_MS`, which #79 replaced with `inviteExpiry.ts`. It now checks the real rule: a convention's invite lasts until the event starts by default, and up to 400 days when chosen. The scenario record still said "stops at 50 members"; it is now PASS.
- **Z-01:** `functions/test_acceptance/children_data.test.ts`: only a linked parent or `participants.edit` enters a child, committee leads and volunteers cannot read a birth date, and counts carry age bands with no birth date. PASS, with the lawyer's approval still needed before prod.
- **PA-05:** `functions/test_acceptance/guests_counted.test.ts`: participants with no account, a child included, are counted.
- All three are added to `finished_scenarios.json`. Locally, the gate reports 61 finished scenarios green. The other backend acceptance failures (N-08, N-09, N-10, N-14, N-18, N-21, S-03) are the same planned later-stage gaps as on main.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
