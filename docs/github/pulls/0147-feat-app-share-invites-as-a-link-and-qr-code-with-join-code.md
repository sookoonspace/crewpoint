# Pull request #147: feat(app): share invites as a link and QR code with /join/:code

- **State:** merged
- **Opened:** 2026-11-11 by sookoonspace
- **Closed:** 2026-11-11
- **Merged:** 2026-11-11
- **Branch:** `feat/79-invite-link-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/147

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #79 (app side; the server landed in #146).

## What
- **Invite sheet:** shows the link (`https://<flavor web host>/join/CODE`), its QR code, the code, the role and the expiry. The organizer changes the expiry to 24 hours, 7 or 30 days, until the event starts or ends, or a date of their choice (up to 400 days, a whole registration period); the link stays the same. "Replace link" rotates it. Copy link and Share (text includes the link and code). Loading, offline and retry states; strings moved to `context.strings.invites`.
- **`/join/:code`** (`JoinScreen`, top-level): shows the event, start date and role, then joins with one tap and opens the event. Drafts ("not open yet, the organizer still needs to publish it"), ended and full events are explained without a join button; someone already in it gets "Open the event"; unknown or expired links say to ask for a new one. "Joining needs a connection." with retry when offline.
- **Router:** signed-out and first-time visitors go through onboarding and sign-in with `?from=/join/CODE` and come back; only `/join/` paths are accepted as a return.
- **Web path URLs** (`usePathUrlStrategy`), so `/join/CODE` reaches the router. Hosting already rewrites all paths to `index.html`.
- **New dependency:** `qr_flutter ^4.1.0` (resolved exactly 4.1.0) behind `IQrRenderer` / `qrRendererProvider`; `flutter_web_plugins` from the SDK.
- GAP-CON-01 joins the finished list.

## Tests
- `flutter test`: 1,337 passed. New: `invite_test.dart` (expiry choices, link), `invite_journey_test.dart`, `join_journey_test.dart` (both incl. 375 px at 200% text in dark mode), router return-to-invite tests.
- `flutter analyze`, `custom_lint` clean; release web build OK. App acceptance: the same 6 known gaps.

## Note
Scanning the QR on a real phone needs the web app (hosting) deployed to dev.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
