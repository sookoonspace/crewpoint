# Pull request #2: feat(auth): auto-create Firestore user doc on first sign-in

- **State:** open
- **Opened:** 2026-05-05 by sookoonspace
- **Branch:** `feat/auto-create-firestore-user-doc`
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/pull/2

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary

Wire `createUserIfNotExists` into `AuthNotifier`'s `authStateChanges` listener so that a Firestore `users/{uid}` document is materialised on the very first authenticated emission — sourcing `displayName`/`photoUrl`/`providerIds` from Firebase Auth and falling back to a derived name when the provider returns none (notably Apple after first sign-in).

> **Stacked on top of #1** — base is `docs/readme-refresh` because this feature depends on the projection-split user-doc schema introduced there. Merge order: #1 first, then this PR.

Spec: `ai_specs/auto-create-firestore-user-doc-spec.md`
Plan: `ai_specs/auto-create-firestore-user-doc-plan.md`

## Changes

**Phase 1 — data layer:**
- New pure helper `lib/app/features/auth/domain/display_name_helper.dart` → `deriveDisplayNameFromEmail(String?)`. Strips `+`-tag, splits on `.`/`_`/`-`, title-cases tokens, falls back to `'CrewPoint user'` for empty/no-local-part input.
- Extended `IUserRepository.createUserIfNotExists` signature with optional `String? photoUrl` (public doc, omitted when null) and `List<String> providerIds = const []` (private subdoc).
- Updated `FirestoreUserRepository` to write the new fields; idempotency on the public-doc existence check is preserved.

**Phase 2 — consumer wiring:**
- `AuthNotifier.build()` now fires `unawaited(_ensureUserDoc(user))` on every non-null `authStateChanges` emission and on the cold-start `currentUser` path so cached sessions self-heal.
- Untyped `catch (e, st)` absorbs `FirebaseException` (offline/rules-denial), generic `Exception`, and any sync throw — error is logged via `dart:developer.log(name: 'auth')` and swallowed; auth state still transitions to `Authenticated`.
- `lib/app/core/providers.dart` wires the concrete `FirestoreUserRepository`. Constructor's `userRepository` is optional (null short-circuits) so 11 unrelated widget/layout/router tests don't need to be churned.

## Testing

- 6 new unit tests for `deriveDisplayNameFromEmail` (happy path, numeric, plus-tag, single-char, underscore + mixed case, fallback)
- 3 new repository tests (write photoUrl + providerIds, null/empty defaults, no-overwrite-on-existing)
- 5 new `AuthNotifier` tests (call count, sign-out no-op, derived-name fallback, FirebaseException swallow, repeat emission)
- New `FakeUserRepository` fixture captures call args
- Full suite: 256 tests pass; `flutter analyze` clean
- `firestore.rules` and `functions/` untouched (per spec — verified by git diff)
- Per-method handlers (`signInWithEmail`/`signUpWithEmail`/`signInWithGoogle`/`signInWithApple`) unchanged — listener is the only call site

## Test plan (manual, post-merge)

- [ ] Fresh install on simulator → Google sign-in → Firestore console shows public doc with `displayName`+`photoUrl` and private subdoc with `email`, `providerIds: ['google.com']`, `preferences`, timestamps
- [ ] Sign out + sign in again with same account → no duplicate writes; doc unchanged
- [ ] Apple sign-in (clean install) → `photoUrl` is null, `providerIds: ['apple.com']`, displayName populated
- [ ] Manually delete the Firestore doc while signed in → background app → reopen → doc recreated on cold-start emission

🤖 Generated with [Claude Code](https://claude.com/claude-code)
