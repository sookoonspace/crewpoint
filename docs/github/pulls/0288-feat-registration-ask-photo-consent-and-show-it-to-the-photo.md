# Pull request #288: feat(registration): ask photo consent and show it to the photographer

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/photo-consent-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/288

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #247. The app half; the server half was #287.

## What

- **The form** asks **Photos and videos** on each person's card: Yes or No, unanswered until chosen. The help says a parent or guardian answers for a child.
  - The review lists each person's answer.
  - Drafts keep it, editing a registration restores it, and only answered people send it.
- **Photo consent screen** (`photo-consent`, hub entry for `photoConsent.read` only):
  - **Said no** and **Not answered yet**, with counts;
  - each row has a coloured status icon (with a screen-reader label), the name, group name and age band;
  - a name search, and the note "Treat anyone who hasn't answered yet as a no.";
  - before the server has built a list, it says when one appears.
  - It reads only the server's list, never the roster.
- **Counts**: a Photos and videos section with Yes, No and Not answered, once the server keeps them.
- **Keeping answers safe:** the organizer's person form and group screen save private details as a whole document, which would have dropped a photo answer. `ParticipantPrivate` and `PersonDraft` now carry `photoConsent` through unchanged.
- **Fix:** on age-only events, typing an age rebuilt the person from scratch and lost their ID, opt-outs and waiver acceptances, so an edit could save them as someone new. It now uses `copyWith` (with `clearAge`).
- **Strings:** a new translated group, `PhotoConsentStrings`, and the form's two strings, in English and Gujarati. "See photo consent" was already added in #287.
- **Records:** CLAUDE.md is updated. **Z-02** is PASS and on the finished list. The report is regenerated: 40 PASS, 72 finished scenarios green, and the same 11 planned gaps fail.

## Tests

- Domain (3): what's sent, drafts and the registration being edited, and the age fix.
- Journeys:
  - **Z-02** on the form: three people, two answers and one left unanswered; the review and the payload;
  - the Photo consent screen: the photographer's view and search, no access without the permission, before a list exists, and the hub entry for the photographer only;
  - the screen at 320 px with 200% text in dark mode;
  - the Counts totals;
  - an organizer's edit keeping a person's photo answer.
- `flutter analyze` and `dart run custom_lint`: no issues. `flutter test`: 1,913 passed. cspell and the naming guardrail pass.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
