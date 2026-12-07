# Issue #241: Stage 2A: Light sign-in for registration

- **State:** open
- **Opened:** 2026-11-21 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/241

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
The light sign-in Register needs: email sign-in links through the flavor's Hosting domain with App Links and Universal Links, the "different device" and "expired link" screens, Firebase phone codes limited to the US, Canada and the UK, Google and Apple as today, asked only when the event requires an account, with onboarding deferred until the app is next opened normally.

## Required context
- Spec #233 Req 9 (sign-in bullet), 12; Technical Decision 5; Testing Strategy 5 and 7.
- `IAuthService` and its fakes; onboarding redirect in `app_router.dart`; `AccountLinkListener`.
- Firebase Dynamic Links no longer exist; email links use the Hosting domain. Android `assetlinks.json`, iOS `apple-app-site-association`, per flavor; don't hand-edit `firebase_options*`.
- `pubspec.yaml`: exact resolved versions for any incoming-links package.

## Acceptance criteria
- [x] `IAuthService` gains send/complete email sign-in link and send/confirm phone code; the email is sent with CrewPoint's own wording.
- [ ] The link opens the web app on the flavor's Hosting domain, finishes sign-in and returns to where the person started; App Links and Universal Links association files and app settings per flavor open the installed app instead.
- [x] Opened on another device: "Confirm your email to finish signing in" with the email field and Continue; a different address shows "This link was sent to a different email".
- [x] An expired or used link shows "This sign-in link has expired or was already used" with **Send a new link**; phone code and Google or Apple stay on the same screen.
- [ ] Phone codes are limited to US, CA and GB in Firebase settings; the same email by any method is one account (L-06).
- [x] Register and `/e/:eventSlug/registration` ask for sign-in only when the event requires an account, and return straight to the form; someone who signed in only to register sees onboarding the next time they open the app normally (Req 9).
- [x] `IIncomingLinkSource` (stream of opened links including the launch link) with a fake that pushes links; no widget calls a plugin directly.
- [x] Widget tests for the sign-in screens (other device, expired link); router tests for `/e/:eventSlug/registration` signed out, new and signed in.
- [ ] Manual check recorded: a link opened on iPhone and Android, with and without the app, and on a second device; a real SMS code to US, Canadian and UK numbers.
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 3
- Requirements: 9, 12
- Technical Decisions: 5
- Testing Strategy: 3, 5, 7
- Interview Ledger: L8, L23, L25, L30

## Blocked by
- #240

## Comments

### piwenzi on 2026-11-30

For the open criterion, set `ActionCodeSettings.linkDomain` to each flavor's Hosting domain, along with `handleCodeInApp: true`, `iOSBundleId` and `androidPackageName`. The domain also has to be on that project's Auth authorized domains list. Two things often break this. First, `assetlinks.json` needs the Play App Signing SHA-256, not only your upload key. Second, if you receive links through `app_links`, set `FlutterDeepLinkingEnabled` / `flutter_deeplinking_enabled` to false so Flutter's router doesn't grab the URL first. Test the path that has no app installed, because there the link should fall back to the web app and `isSignInWithEmailLink` should finish sign-in.
