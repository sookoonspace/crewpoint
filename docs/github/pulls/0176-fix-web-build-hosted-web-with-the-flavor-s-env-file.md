# Pull request #176: fix(web): build hosted web with the flavor's env file

- **State:** merged
- **Opened:** 2026-11-17 by sookoonspace
- **Closed:** 2026-11-17
- **Merged:** 2026-11-17
- **Branch:** `fix/hosting-predeploy-env`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/176

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Found while rolling Stage 1 out to dev for #94. The Hosting predeploy in `firebase.json` ran `flutter build web` without `--dart-define-from-file=.env.<flavor>`, so the hosted web app had no `SENTRY_DSN` and crash reporting (#92) stayed off there. All three targets now read their env file, and the dev hosting doc matches.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
