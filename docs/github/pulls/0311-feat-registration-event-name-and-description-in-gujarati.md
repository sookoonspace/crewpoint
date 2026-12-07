# Pull request #311: feat(registration): event name and description in Gujarati

- **State:** merged
- **Opened:** 2026-12-06 by sookoonspace
- **Closed:** 2026-12-06
- **Merged:** 2026-12-06
- **Branch:** `feat/event-gujarati-title`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/311

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #254.

## What changes
- **Organizers:** if an event uses Gujarati, the edit event screen has Gujarati boxes for the name and description. Emptying a box clears that text.
- **Storage:** the text is saved on the event as `translations: {gu: {title, description}}`. Rules allow only that shape: a name up to 200 characters and a description up to 5,000. Each field is written only when it changed, because an archived event allows only a restore.
- **Device copy:** Drift v19 adds a `translations` column, with a migration and its test.
- **Pages:** the event page, sign-in, the registration form, RSVP and my registration show the Gujarati name, and the event page also shows the Gujarati description. This is for people using the app in Gujarati. English shows where no Gujarati was given.
- **Emails:** any email that names the event uses its Gujarati name for a Gujarati recipient. This is done in one place, when the email is sent.
- **Not changed:** the server-rendered first page and link previews stay in English.

## Checks run locally
- `flutter analyze` and `custom_lint`: no issues.
- `flutter test`: 2,052 passed.
- Server `npm run build` and `npm test`: 108 suites, 1,864 tests passed.
- Acceptance gate: all 80 finished scenarios green.
- cspell: no issues.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
