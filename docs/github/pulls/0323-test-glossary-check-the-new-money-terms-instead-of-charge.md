# Pull request #323: test(glossary): check the new money terms instead of Charge

- **State:** merged
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-08
- **Merged:** 2026-12-08
- **Branch:** `fix/glossary-guardrail-fee`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/323

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #321.

#322 renamed the glossary's Charge to Fee and added Refund, Balance due, Donation and Expense, but the naming guardrail still required a `Charge` line, so `flutter.yml` failed on main. The test now checks the new terms.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
