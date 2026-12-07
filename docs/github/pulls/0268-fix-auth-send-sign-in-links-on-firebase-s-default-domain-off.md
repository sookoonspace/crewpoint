# Pull request #268: fix(auth): send sign-in links on Firebase's default domain off prod

- **State:** merged
- **Opened:** 2026-11-25 by sookoonspace
- **Closed:** 2026-11-25
- **Merged:** 2026-11-25
- **Branch:** `fix/sign-in-link-domain`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/268

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

- `sendSignInLink` sets `linkDomain` only for a custom domain (`linkDomainFor`: prod → `crewpoint.sookoon.space`). Dev and stg leave it out, so Firebase sends links on `<project>.firebaseapp.com/__/auth/links`.
- Android: a second `autoVerify` intent filter on `${appLinkAuthHost}` for `/__/auth/links` (dev `crewpoint-dev.firebaseapp.com`, stg `crewpoint-stg.firebaseapp.com`, prod its own domain).
- iOS: `applinks:$(APP_LINK_AUTH_HOST)` in `Runner.entitlements`, set in each flavor's xcconfigs.
- `docs/ops/sign-in.md` and CLAUDE.md describe the link domains.

## Why

Found in the #241 checks on dev: Register → "Email me a link" showed "Could not send the link". The function failed with `auth/invalid-hosting-link-domain` ("This cannot be a default hosting domain (web.app or firebaseapp.com)"). The emulator doesn't check the link domain, so the tests passed.

## Checked

- A new test for `linkDomainFor` failed before the change; `signInLink.test.ts` passes (7).
- On crewpoint-dev, Firebase makes a link without `linkDomain` on `crewpoint-dev.firebaseapp.com/__/auth/links`, and a clean Chrome following it lands on `crewpoint-dev.web.app/auth/link?to=/e/checks-2026/register` with the sign-in code (nothing sent, nothing signed in).
- `crewpoint-dev.firebaseapp.com` serves the same `assetlinks.json` and `apple-app-site-association` as `web.app`, listing `/__/auth/links`.
- The dev Android manifest merges with both hosts. A full Android build currently fails on main for an unrelated reason (`firebase_auth` 6.5.7 against `firebase_core` 4.15.2), fixed separately.

Needs a functions deploy to dev to take effect.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
