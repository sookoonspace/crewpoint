# Pull request #280: feat(registration): keep drafts on the device and the server

- **State:** merged
- **Opened:** 2026-11-26 by sookoonspace
- **Closed:** 2026-11-26
- **Merged:** 2026-11-26
- **Branch:** `feat/registration-drafts`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/280

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #243.

## What

- **Device copy (Req 23):** `IDraftStore` (`core/services/draft_store.dart`, `draftStoreProvider`) keeps the form as typed in SharedPreferences, which is browser storage on the web and the app's storage on phones. `MemoryDraftStore` stands in for it in tests.
  - One draft per event and person (`registration:<slug>:<uid>`), saved on every change and cleared once submitted.
  - It holds the form's `submissionId`, so a resubmit after a reload is the same submission (Req 25).
- **Server copy (Req 24, TD 8):** `saveRegistrationDraft` keeps one `registrations` document per contact with status `draft`, the form as `draft` and the device's time as `draftSavedAt`.
  - An older copy never replaces a newer one. Drafts take no places and write no Participants.
  - The form saves 3 seconds after typing stops, and at once on moving between steps.
  - "Saved", "Saving" or "Not saved yet: no connection" shows at the top, with icon and colour.
- **Restore:** `getRegistrationForm` returns the draft, and reopening the form restores the newer of the device's and the server's copies. A draft isn't "already registered", and "my registration" ignores it.
- **Submit (Req 25):** it asks `IConnectivity` first. Offline, it says "You're offline. Your answers are kept; submit when you're back online." and sends nothing; it's never queued. `submitRegistration` turns the draft into the registration on the same document.
- **Strings:** English and Gujarati (ARB). CLAUDE.md is updated.

## Tests

- **Server** (`registrationDraft.test.ts`): one draft replaced in place; an older copy kept out; the form returns it; my registration ignores it; Submit converts it on the same document and further drafts are refused; refusals.
- **App:** draft round trip; the `SharedPreferencesDraftStore` (save, load, clear, unreadable).
- **Journeys:**
  - saved after the pause and on moving steps;
  - offline: kept on the device, the indicator, the Submit message, then Submit once back online;
  - a reload restores the draft, and a double submit after it is one registration with the original `submissionId`;
  - the newer of device and server wins;
  - 320 px, 200% text, dark mode, English and Gujarati, with the offline indicator.
- `flutter analyze`, `custom_lint`: no issues. `flutter test`: 1,869 passed. `npm test`: 1,606 passed. cspell clean.

Note: drafts write no Participants, so the people in drafts aren't in Counts' not-yet-confirmed line. The Registration summary (#249) can count drafts from the registrations themselves.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
