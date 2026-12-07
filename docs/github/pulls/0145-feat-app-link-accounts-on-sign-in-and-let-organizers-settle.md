# Pull request #145: feat(app): link accounts on sign-in and let organizers settle matches

- **State:** merged
- **Opened:** 2026-11-10 by sookoonspace
- **Closed:** 2026-11-10
- **Merged:** 2026-11-10
- **Branch:** `feat/78-account-linking-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/145

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #78 (app side; the server landed in #144).

## What
- **Linking on sign-in** (Req 46, X-05, L-01, L-02): `accountLinkerProvider` calls `linkMyParticipants` once per account per session when the email is verified (Google and Apple count; a password user once "I've verified" refreshes, which now also refreshes the ID token so the server sees `email_verified`). `AccountLinkListener` in the signed-in shell keeps it running and says "You've been linked to your registration in 1 event."
- **Link accounts screen** (`people/links`): organizers with `participants.edit` and `participants.readPrivate` see "2 people are waiting to be linked" on the roster, pick the right adult record, or the group when only children matched (children are never offered), or mark "Not a match". Loading, empty, error and offline states; a failed link keeps the choice to retry.
- **Own record:** a linked person with no group sees "Your record" on the roster and can open it, and nobody else's.
- **Unnamed entries** left by deleted accounts show as "Unnamed person", with a note on the record.
- **Fix:** saving private details now writes back the imported email, which linking matches on (it was dropped before).
- X-05 and Z-04 join the finished list. L-01 and L-02 still need the live sign-in check in #94.

## Tests
- `flutter test`: 1,314 passed. New: `account_linker_test.dart`, `account_link_listener_test.dart`, `link_requests_journey_test.dart` (incl. 375 px at 200% text in dark mode), repository cases.
- `flutter analyze` and `custom_lint` clean. App acceptance: the same 6 known gaps.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
