# Pull request #312: test(registration): drive the registration path in Gujarati end to end

- **State:** merged
- **Opened:** 2026-12-06 by sookoonspace
- **Closed:** 2026-12-06
- **Merged:** 2026-12-06
- **Branch:** `feat/registration-gujarati-journey`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/312

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #254. This is the last piece of the Gujarati work.

## What changes
- **Walk-through test:** a new journey test takes a signed-out visitor through the whole path in Gujarati:
  - the event page, with the Gujarati name, description and what's included
  - sign-in with a phone code, with the Google button in Gujarati
  - the form, with the organizer's Gujarati section, question and choices; a question with no Gujarati stays English
  - a waiver in Gujarati
  - the review and the result
  - "my registration", with the Gujarati name and note

  Answers keep the English choice.
- **Scenario tests:**
  - **A-03** now passes. The old check expected the word દેરોદ in the app's code, but event names are each event's data. It now checks the approved spelling list (દેરોદ, with ડેરોડ marked wrong) and the event name and description in English and Gujarati, on the server and on the event page.
  - **B-09** now passes. Its last gap, organizers' questions in Gujarati, is closed.
  - **U-03** stays partial. Gujarati now renders in tests on screens (320 px at 200% text, light and dark, with the Gujarati font) and in emails (UTF-8, subject, text and HTML). PDFs still lose Gujarati (#29), and phones are checked by hand later.
- **Records:** A-03 and B-09 are added to the finished list. The scenario record and report are updated, and the issue's criteria are ticked, except the merge-and-deploy one.
- **Test setup:** the sign-in test harness now keeps an event page, form or registration that a test sets before it starts.

## Known gap
Sign-in error messages from Google or Apple (for example, a failed sign-in) are still English. Everything else on the guest's path is translated.

## Checks run locally
- `flutter analyze` and `custom_lint`: no issues.
- `flutter test`: 2,053 passed.
- Server build: passes.
- Acceptance gate: 82 finished scenarios green.
- cspell: no issues.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
