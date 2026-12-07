# Issue #31: Web FCM: no VAPID key, and the messaging service worker is hardcoded to the dev project

- **State:** open
- **Opened:** 2026-08-15 by sookoonspace
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/issues/31

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Symptom

Web FCM cannot register a token, and `web/firebase-messaging-sw.js` is **never registered** in any current dev build. Verified by loading a release web build (`flutter build web --release --dart-define=FLAVOR=dev`) in Chrome and querying `navigator.serviceWorker.getRegistrations()` — it returns **zero registrations**.

## Cause

`lib/app/core/providers.dart:134`:

```dart
const _firebaseVapidKey = String.fromEnvironment('FIREBASE_VAPID_KEY');
```

passed on at line 142 as:

```dart
vapidKey: _firebaseVapidKey.isEmpty ? null : _firebaseVapidKey,
```

`.env.dev` contains only commented-out placeholders — `MAPS_API_KEY` and `SENTRY_DSN`, both commented — and no `FIREBASE_VAPID_KEY` at all. The same is true of `.env.stg` and `.env.prod`. Nothing else defines it, so `String.fromEnvironment` resolves to the empty string and `getToken()` receives `null` on web.

Without a VAPID key, `FirebaseMessaging.getToken()` cannot complete on web, and the messaging service worker is registered by the plugin as part of that flow. No key → no token → no worker.

## Why this hasn't been noticed

`docs/guide/README.md` constraint 4 tells testers:

> **No FCM web push delivered to users yet.** Phase 6.2 schema landed (platform-tagged token storage), user-facing delivery deferred. Chrome and Safari testers will receive **zero** push notifications — this is expected.

That framing says delivery was *deferred*. The more basic situation is that registration never starts, because there is no key configured. Both produce "no notifications", so the constraint has been absorbing this gap.

## What is *not* wrong

The service worker file itself is healthy. Registering `/firebase-messaging-sw.js` manually in the same build reaches **`state: "activated"`** with both `importScripts` pinned to Firebase JS compat **12.17.0** (bumped from 10.13.2 in Wave 3b, #20). A worker whose `importScripts` 404'd or whose `firebase.initializeApp` threw would fail during evaluation and never activate, so the file and its version pin are sound.

This is therefore a **configuration gap, not a code or dependency defect**, and it predates the dependency refresh.

## What picking this up involves

- [ ] Generate a Web Push certificate key pair in Firebase console → Project settings → Cloud Messaging → Web configuration, for each of `crewpoint-dev`, `crewpoint-stg`, `crewpoint-prod`.
- [ ] Decide where the key lives. It is a **public** VAPID key, so it is not a secret in the way an API key is — but it is per-project, so it belongs with the per-flavor config rather than hardcoded. `.env.<flavor>` already flows in through `--dart-define-from-file`, which is the path `providers.dart` documents.
- [ ] Confirm `web/firebase-messaging-sw.js`'s hardcoded `firebase.initializeApp({...})` block matches the flavor being built. It currently carries dev values, and the file's own header notes "a per-flavor build script can replace this file at deploy time if flavor parity is needed" — that script does not exist yet.
- [ ] Verify end to end: load the app signed in, grant notification permission, confirm a registration appears for `firebase-messaging-sw.js`, and confirm a token is written to the platform-tagged token store from Phase 6.2.
- [ ] Update `docs/guide/README.md` constraint 4 to describe the real state once fixed.

## Related

- #20 Wave 3b — where this surfaced; the service worker was bumped to 12.17.0 there
- Spec #16 requirement 23 — the DevTools service-worker check that exposed it
- `lib/app/core/providers.dart:128-142`, `lib/app/core/services/fcm_service.dart`

## Comments

### sookoonspace on 2026-08-16

## Correction to the diagnosis above

**The service worker does register — but only once signed in.** My original finding was measured against an app sitting at `/onboarding`, where FCM never attaches, so nothing had registered yet. I generalised from that to "the plugin never registers the worker", which is wrong.

Re-tested against a signed-in session (release web build, `--dart-define=FLAVOR=stg`, reaching `#/dashboard`):

```
serviceWorkers: [{ script: ".../firebase-messaging-sw.js", state: "activated" }]
swCount: 1
```

Registered and activated on its own, with no manual intervention.

## What still stands

- `FIREBASE_VAPID_KEY` genuinely is not defined anywhere. `.env.dev`, `.env.stg` and `.env.prod` contain only commented-out placeholders, so `String.fromEnvironment('FLAVOR'...)`'s sibling at `providers.dart:134` resolves to the empty string and `getToken()` receives `null` on web.
- `web/firebase-messaging-sw.js` hardcodes `projectId: 'crewpoint-dev'` (lines 30-36). The file's own header at line 15 documents this — "dev → projectId `crewpoint-dev` (default; ships as-is)" — and refers to a per-flavor build script that does not exist. **A stg or prod web build ships a service worker pointed at the dev project.**

## What that means for the title

The registration claim in the title is too strong. The accurate framing is: the worker registers, but web push cannot obtain a token without a VAPID key, and on non-dev flavors the worker is configured against the wrong Firebase project.

The second point is arguably the more serious of the two, and it is independent of the VAPID question.
