# Pull request #264: chore(firestore): turn on the rateLimits TTL in the indexes file

- **State:** merged
- **Opened:** 2026-11-25 by sookoonspace
- **Closed:** 2026-11-25
- **Merged:** 2026-11-25
- **Branch:** `chore/ratelimits-ttl`
- **Labels:** chore
- **Link:** https://github.com/sookoonspace/crewpoint/pull/264

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

- Adds a `rateLimits.expiresAt` field override with `"ttl": true` (and no single-field indexes, since nothing queries it) to `firestore.indexes.json`.
- Updates `docs/ops/app-check-and-public-pages.md` to say the TTL ships with `firebase deploy --only firestore:indexes`, not gcloud.

## Why

`getEventPage` and `sendSignInLink` (#262, #263) write fixed-window counts to `rateLimits` with `expiresAt`. The doc said to turn the TTL on with gcloud, but this file already declares field overrides, so an index deploy would find a setting it doesn't list. Declaring it here keeps dev, stg and prod the same.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
