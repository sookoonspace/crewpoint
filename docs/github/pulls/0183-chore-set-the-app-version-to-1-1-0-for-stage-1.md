# Pull request #183: chore: set the app version to 1.1.0 for Stage 1

- **State:** merged
- **Opened:** 2026-11-17 by sookoonspace
- **Closed:** 2026-11-17
- **Merged:** 2026-11-17
- **Branch:** `chore/version-1.1.0`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/183

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Every build so far was 1.0.0, so `config/app.minVersion` could not tell the Stage 1 build from older ones. This sets the app to 1.1.0+2, so dev's `minVersion` can be raised to 1.1.0 for the permissions cutover (#66).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
