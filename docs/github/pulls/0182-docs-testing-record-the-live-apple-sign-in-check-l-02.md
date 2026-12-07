# Pull request #182: docs(testing): record the live Apple sign-in check (L-02)

- **State:** merged
- **Opened:** 2026-11-17 by sookoonspace
- **Closed:** 2026-11-17
- **Merged:** 2026-11-17
- **Branch:** `docs/record-apple-sign-in`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/182

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Apple sign-in was checked live on the iOS simulator (iPhone 16e, iOS 26.3) against crewpoint-dev, sharing the real email. Apple was added to the owner's existing account (alongside Google), the email stayed verified, and the Owner role was kept.

- `scenarios.json`: L-02 is now PASS, a recorded manual result.
- Report regenerated: 31 PASS, 3 NOT RUN.
- Work items: #94's remaining criteria are ticked, and so is #95's "every scenario has a passing test or a recorded manual result".

Closes #94.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
