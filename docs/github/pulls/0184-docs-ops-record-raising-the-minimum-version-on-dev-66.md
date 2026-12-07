# Pull request #184: docs(ops): record raising the minimum version on dev (#66)

- **State:** merged
- **Opened:** 2026-11-17 by sookoonspace
- **Closed:** 2026-11-17
- **Merged:** 2026-11-17
- **Branch:** `docs/record-min-version`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/184

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

The last dev step of the permissions cutover.

- `config/app.minVersion` is `1.1.0` on crewpoint-dev. The app went to 1.1.0 in #183, and dev Hosting was redeployed from `cb97e9b` first, so the website serves 1.1.0.
- A 1.0.0 build on the iOS simulator showed the upgrade screen; the 1.1.0 build opened normally.
- `docs/ops/permissions-cutover.md`: log row added.
- `ai_specs/todo.md`: the stg rollout, deferred by the owner on 2026-11-06, is now a backlog item.
- Work items: #66's criteria are ticked.

Closes #66.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
