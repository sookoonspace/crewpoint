# Pull request #309: feat(registration): event words in Gujarati

- **State:** merged
- **Opened:** 2026-12-06 by sookoonspace
- **Closed:** 2026-12-06
- **Merged:** 2026-12-06
- **Branch:** `feat/registration-gujarati`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/309

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

First piece of putting registration into Gujarati: the event's own words.

## What changes
- Every event word (group, session, registration and the rest) has Gujarati forms. The defaults use the approved terms.
- Templates give their renamed words in Gujarati too, for example Family → પરિવાર and Guest party → મહેમાન પરિવાર. These are new template versions; existing events keep their copy.
- When an event's languages include Gujarati, Event settings → Words used in this event shows Gujarati boxes for each word.
- Gujarati screens and Gujarati emails use these words. Before, an English word ended up in the Gujarati sentence ("તમારા Groupને").
- When the organizer has renamed a word in English but left the Gujarati empty, the English word shows, as the spec says.
- Screens that are still English-only keep English words.
- The spelling check now also reads the Gujarati words in the defaults and templates.

## Tests
- Resolver tests on the server and in the app.
- A Gujarati email now uses Gujarati words.
- In Event settings, the Gujarati boxes appear and are saved.
- The event page in Gujarati uses the Gujarati word.

Locally, all of these pass: flutter analyze, custom_lint, flutter test, npm build, npm test (107 suites) and the acceptance gate.

Part of #254

🤖 Generated with [Claude Code](https://claude.com/claude-code)
