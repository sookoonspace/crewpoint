# Issue #240: Stage 2A: Public event page and routes

- **State:** open
- **Opened:** 2026-11-21 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/240

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
The public entry to an event: an unauthenticated event page callable with App Check and rate limits, the `/e/:eventSlug` route outside the shell with no sign-in or onboarding, the router's public-route rules, open/closed states, the QR code, and a small server-rendered first page with link-preview tags that the Flutter app takes over, measured against the speed budget.

## Required context
- Spec #233 Req 9, 10, 11 (QR), 13a (event page), 14, 69, 70; Technical Decision 3; Testing Strategy 3.
- Router: `lib/app/core/router/app_router.dart` (`_RouterRefresh`, `?from=` accepting only `/join/` today), `/join/:code` (`JoinScreen`), `previewInvite`.
- Hosting rewrites in `firebase.json`; `scripts/build_web.sh`; `docs/web-hosting-guide.md`; `docs/testing/load-baselines.md`.
- `qrRendererProvider`, `FakeQrRenderer`.

## Acceptance criteria
- [x] The event page callable accepts visitors who aren't signed in and returns only public fields: title, dates, time zone, venues, description, what is included, the deadline and whether places remain (never a number, other participants or money) (Req 10).
- [x] Firebase App Check is required on it (started only in `main`; tests and emulators skip it), and about 60 opens a minute from one address are allowed; beyond that the page shows "Please try again in a few minutes" (Req 13a).
- [x] Events are reached only by slug; event IDs are never returned. A `draft` event shows "Not open yet" without details; `ended` or `archived` shows that registration has closed (Req 14).
- [x] `/e/:eventSlug` is a top-level route needing no sign-in and skipping onboarding for signed-out, new and signed-in visitors; `?from=` also accepts `/e/` and `/r/` paths and still refuses anything else (Req 9).
- [x] The page shows a QR code of its link (Req 11) and, for open events, Register.
- [x] A Hosting rewrite sends `/e/:eventSlug` to a function that renders a small page with the title, dates, place, a Register button and link-preview tags (event name, cover photo); the Flutter app loads behind it and takes over (Req 69).
- [ ] Speed measured under Req 69's conditions (Chrome DevTools "Fast 4G", 4x CPU slowdown, empty cache, release build on dev Hosting, median of 5 runs, plus one real mid-range Android check): content (title, dates, place visible) within 4 s, usable (Register tappable, first field typeable) within 6 s; results recorded in `docs/testing/load-baselines.md`. A miss is reported to the owner, not accepted silently.
- [ ] Works on iOS Safari 16+, Chrome on Android, and desktop Chrome, Safari, Edge and Firefox (Req 70).
- [x] Router tests open `/e/:eventSlug` signed out, new and signed in, and refuse a `from=` outside `/join/`, `/e/` and `/r/`; backend tests for public fields only, draft and ended states, and the rate limit.
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 1
- Requirements: 9, 10, 11, 13a, 14, 69, 70
- Technical Decisions: 3, 13
- Testing Strategy: 2, 3, 7
- Interview Ledger: L5, L14, L21, L23, L28

## Blocked by
- #239
