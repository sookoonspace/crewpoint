# Pull request #310: feat(registration): organizers' own text in Gujarati

- **State:** merged
- **Opened:** 2026-12-06 by sookoonspace
- **Closed:** 2026-12-06
- **Merged:** 2026-12-06
- **Branch:** `feat/registration-gujarati-text`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/310

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Second piece of putting registration into Gujarati: the organizer's own text.

## What changes
- **Registration settings:** when an event's languages include Gujarati, each of these gets a Gujarati box beside it: what's included, the contact line, each section name, the after-registration note and the replacement note. If a Gujarati box is left empty, the English shows.
- **Questions** (Fields screen): the editor gets a Gujarati question box and a "Choices in Gujarati" box, one choice per line in the same order as the English. A blank line keeps the English for that choice, and more Gujarati lines than English ones are refused.
  - Answers still store the English choice, so filters, counts and exports don't change.
  - The database rules allow only this shape (`gu: {label, options}`).
  - Saved templates keep it.
- **Guests reading in Gujarati** (the form, its review and the RSVP page):
  - The Gujarati questions and choices show.
  - The answer box's own text ("required", "Yes/No", "Choose an answer"…) is in Gujarati.
  - The Google and Apple buttons on the sign-in panel are in Gujarati.
  - The People screens stay English, as planned.
- **Test fix:** the fake server merged the registration settings instead of replacing them, so a cleared text stayed. It now replaces them, as the real one does.

## Tests
- Model, rules, the form and RSVP views, saved templates, both editors, the form and RSVP page in Gujarati, and the sign-in buttons.
- Locally, all of these pass: flutter analyze, custom_lint, flutter test, npm build, npm test (107 suites), cspell and the acceptance gate.

This needs the Firestore rules deployed alongside the functions, because the rules for questions changed.

Part of #254

🤖 Generated with [Claude Code](https://claude.com/claude-code)
