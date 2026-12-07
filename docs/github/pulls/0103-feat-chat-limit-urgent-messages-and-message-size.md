# Pull request #103: feat(chat): limit urgent messages and message size

- **State:** merged
- **Opened:** 2026-11-04 by sookoonspace
- **Closed:** 2026-11-04
- **Merged:** 2026-11-04
- **Branch:** `feat/urgent-message-limits`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/103

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Implements #52, part of Stage 1 (#44). Finishes FND-04.

- **Permission:** sending urgent needs `chat.urgent`, on the server and in the UI. Owners and admins hold it until the cutover in #66, so plain members lose urgent sending here, which matches the Participant preset.
- **Rate limit:** past a rate per sender per event (default 5 an hour, or `settings.urgentRatePerHour`), the message is saved, sends no urgent push, and is flagged `urgentPushSkipped`. Only the sender sees the explanation on their message.
- **Size:** message text is limited to 4,000 characters in rules and UI.
- **Schema:** Drift moves to v8 for the new flag, with a migration and test.

## Decisions worth a look
- **Sliding one-hour window**, using a clock seam. A skipped message takes no slot, so it does not extend the wait.
- **Rate records** live in `events/{id}/urgentRates/{senderId}`, which clients cannot read or write. Event deletion removes them.

## Test plan
- [x] `flutter analyze` and `dart run custom_lint`: no issues
- [x] `flutter test`: 904 passed, 4 skipped
- [x] `npm run build` and `npm test`: 275 passed, with a mocked push transport
- [x] Gate: FND-01 to FND-04, GE-05, H-07 and N-00 are green

**Deploy note:** the updated trigger and rules must be deployed together with the app. This PR deploys nothing.

Closes #52

🤖 Generated with [Claude Code](https://claude.com/claude-code)
