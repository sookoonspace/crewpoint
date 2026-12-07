# Pull request #177: fix(web): make the Hosting predeploy actually build

- **State:** merged
- **Opened:** 2026-11-17 by sookoonspace
- **Closed:** 2026-11-17
- **Merged:** 2026-11-17
- **Branch:** `fix/hosting-predeploy-build`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/177

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Found while rolling Stage 1 out to dev for #94.

The Firebase CLI warns "Your command contains '=', it may result in the command not running" and then skips the predeploy, so `firebase deploy --only hosting` uploaded whatever was already in `build/web`. On dev that was a build from Nov 12 with no Sentry DSN.

- `scripts/build_web.sh dev|stg|prod`: a release web build with `.env.<flavor>`. It refuses an unknown flavor or a missing env file.
- `firebase.json`: each Hosting target's predeploy is `bash scripts/build_web.sh <flavor>`.
- Hosting docs point at the script.

Checked on dev: the deploy now compiles (47 s) before uploading, and the live `main.dart.js` carries the DSN.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
