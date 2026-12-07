# Pull request #262: feat(registration): add the public event page at /e/:eventSlug

- **State:** merged
- **Opened:** 2026-11-24 by sookoonspace
- **Closed:** 2026-11-24
- **Merged:** 2026-11-24
- **Branch:** `feat/public-event-page`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/262

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #240 (Spec #233 Req 9, 10, 11, 13a, 14, 69, 70). The speed check and the browser check need a dev deploy, so #240 stays open for those two boxes.

## What changes
- **`/e/:eventSlug`** is a top-level route outside the shell. Like `/r/` paths, it never sends anyone to onboarding or sign-in. `?from=` now accepts `/join/`, `/e/` and `/r/` paths and still refuses anything else.
- **The event page** (`EventPageScreen`) shows:
  - the title, dates, time zone, venues with map links, description, what's included and the deadline
  - Places remain, or "Full: you'll join the waitlist" (never a number)
  - the QR code of its link, with Copy and Share, and a language switch
  - Register for open events; invited events point to the personal link instead
  - "Not open yet" for a draft, "Registration is closed" once ended, archived or past the deadline, "Please try again in a few minutes" when rate limited, plus not-found and offline states with Retry
- **`getEventPage`** finds events only by slug and never returns an event ID, people, counts or money. It enforces App Check (skipped under the emulators) and allows about 60 opens a minute per address. Addresses are stored only as hashes, in `rateLimits`, which clients can't read or write and which joins the role matrix.
- **`eventPageHtml`**: Hosting rewrites `/e/**` to it. It renders a small first page with the title, dates, place, Register and link-preview tags (title, description, cover through `/e/:slug/cover.jpg`), then loads the Flutter app, which removes that page once it shows the event. Drafts and unknown names get the plain shell with `noindex`. Pages are cached at the edge for 60 s.
- **App Check** starts only in `main` (`AppCheckStarter`): reCAPTCHA Enterprise on the web with `APP_CHECK_WEB_KEY`, Play Integrity on Android, App Attest on iOS, and debug providers in debug builds. New package `firebase_app_check: ^0.4.9`; it moved `firebase_core` to 4.15.2, and the floor now says so.
- **"What's included"** is added to registration settings (#239) for the page.
- Strings are in English and draft Gujarati, and the review PDF is regenerated.

## Decisions to check
- Register goes to `/e/:eventSlug/register`, a short "Registration opens here soon" screen until #241 and #242 build sign-in and the form.
- The first page is English only. The app then shows the visitor's language.
- "Places remain" counts `registrationTally/current.placesUsed`, which #242 will write. Until then every event shows places remaining.

## Before deploying (`docs/ops/app-check-and-public-pages.md`)
1. Set up App Check for dev: a reCAPTCHA Enterprise key registered in the console, with `APP_CHECK_WEB_KEY` in `.env.dev`. Without it, the deployed `getEventPage` refuses every call.
2. Add a TTL policy on `rateLimits.expiresAt`.
3. Deploy functions and rules, then Hosting. The `/e/**` rewrite needs `eventPageHtml` to exist.

## Verification
- Functions: `npm run build` passes, and `npm test` passes all 1,524 tests. The new tests cover public fields only, slug lookup, draft and closed states, a renamed slug, the rate limit and the first page.
- Backend acceptance: only the 7 known Stage 3 reds.
- Flutter: `flutter analyze` and custom_lint are clean, and `flutter test` passes all 1,786 tests. The new router tests open `/e/:eventSlug` signed out, new and signed in, and check `from=`. The event page journeys run at 320 px with 200% text in dark mode and in Gujarati.
- Flutter acceptance: only the planned reds A-03, J-09, K-03, U-01 and U-03.
- cspell and the naming guardrail are clean.
- **Not done yet:** the speed budget and the browser checks. Both need the page on dev Hosting. The tables are ready in `docs/testing/load-baselines.md`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
