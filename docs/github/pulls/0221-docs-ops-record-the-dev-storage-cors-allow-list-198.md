# Pull request #221: docs(ops): record the dev Storage CORS allow-list (#198)

- **State:** merged
- **Opened:** 2026-11-19 by sookoonspace
- **Closed:** 2026-11-19
- **Merged:** 2026-11-19
- **Branch:** `docs/dev-storage-cors`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/221

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #198 (Spec #186).

The owner approved applying the dev Storage CORS allow-list. `scripts/apply-cors.sh dev` set `infra/storage-cors.dev.json` on `gs://crewpoint-dev.firebasestorage.app`, which had no CORS configuration before.

- `gsutil cors get` shows the allow-list: `GET` and `HEAD` from `https://crewpoint-dev.web.app` and `https://crewpoint-dev.firebaseapp.com`.
- A preflight from `https://crewpoint-dev.web.app` returns `access-control-allow-origin`. One from another origin doesn't.

`docs/ops/storage-cors.md` records this. The in-app check, a cover photo showing on the dev web app, waits for the #198 rules and functions to be deployed to dev, which needs the owner's approval.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
