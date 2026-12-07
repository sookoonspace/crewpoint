# Pull request #263: feat(auth): add light sign-in for registering

- **State:** merged
- **Opened:** 2026-11-24 by sookoonspace
- **Closed:** 2026-11-25
- **Merged:** 2026-11-25
- **Branch:** `feat/light-sign-in`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/263

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #241 (Spec #233 Req 9, 12). The console settings and the device checks need you and a dev deploy, so #241 stays open for those.

## What changes
- **Register and "my registration"** (`/e/:eventSlug/register`, `/e/:eventSlug/registration`) ask for sign-in only on events open to anyone with the link. A signed-out visitor sees:
  - an email link
  - a code texted to a US, Canadian or UK number (a number without a prefix is read in the event's country)
  - Google and Apple

  After signing in they carry on on the same page. Onboarding is skipped and shows the next time the app opens anywhere else. Invited events need no account and point to the personal link. Both pages are placeholders after sign-in until #242 and #244.
- **`sendSignInLink`** (new callable): Firebase's email sign-in link with `linkDomain` on the flavor's Hosting domain, since Dynamic Links are gone. It's sent in our own `signInLink` email template (English and Gujarati) through the outbox, with App Check and rate limits of about 10 an hour per address and 5 per email. It returns only to `/join/`, `/e/` or `/r/` paths.
- **`/auth/link`** (`EmailLinkScreen`, public in the router):
  - On the same device it signs in at once.
  - On another device it shows "Confirm your email to finish signing in", refusing a different address with "This link was sent to a different email".
  - An expired or used link shows "This sign-in link has expired or was already used", with **Send a new link**, a phone code, Google and Apple.
- **`IAuthService`** gains send and complete for the email link and send and confirm for the phone code. `FakeAuthService` covers them.
- **`IIncomingLinkSource`** (`app_links: ^7.2.2`) brings in the launch link and later links; `followIncomingLinks` routes them in `MyApp`. Flutter's own deep linking is off on Android and iOS, so each link arrives once.
- **App Links and Universal Links per flavor:**
  - Android: an `autoVerify` intent filter on `appLinkHost`.
  - iOS: `applinks:$(APP_LINK_HOST)` in the entitlements and xcconfigs.
  - Web: `web/.well-known/assetlinks.json` and `apple-app-site-association`, with an `application/json` header.
- **Hosting now deploys `.well-known`**: `firebase.json` ignored every dot-path before. That also publishes the existing placeholder `apple-developer-domain-association.txt`, as the hosting guide already expects.

## Before it works on dev (`docs/ops/sign-in.md`)
1. In the Firebase console:
   - turn on Email link (passwordless) sign-in and Phone sign-in
   - set the SMS region policy to allow only US, CA and GB
   - keep one account per email
   - add the Hosting domain to the authorized domains
2. Apple Developer portal: the Associated Domains capability on the three App IDs. Automatic signing adds it on the next build.
3. Android release builds are signed with the debug key today, so `assetlinks.json` uses its fingerprint. Add the Play signing key's when Play App Signing is set up.
4. Deploy functions before Hosting, as for #240.

## Verification
- Functions: `npm run build` passes, and `npm test` passes all 1,531 tests. The new tests cover our email with Firebase's link, the return paths and the rate limits.
- Backend acceptance: only the 7 known Stage 3 reds.
- Flutter: `flutter analyze` and custom_lint are clean, and `flutter test` passes. The new journeys cover:
  - the sign-in screens: email sent, too many links, a phone code with a wrong and then a right code, unsupported countries, the same device, another device, a different email, an expired link and a non-link
  - `IIncomingLinkSource`
  - router tests for `/e/:eventSlug/registration` signed out, new and signed in, and onboarding deferred
  - 320 px with 200% text in dark mode, and in Gujarati
- Flutter acceptance: only the planned reds A-03, J-09, K-03, U-01 and U-03.
- cspell, the naming guardrail and the design guard are clean.
- **Not done yet:** the manual checks (links on iPhone and Android with and without the app, a second device, real SMS to US, CA and UK numbers). They need the dev deploy and real devices; the table is in `docs/ops/sign-in.md`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
