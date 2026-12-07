# Pull request #282: feat(registration): change a registration in the app

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/registration-edits-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/282

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #244 (2 of 2, after #281).

## What

- **My registration:** offers "Change my registration", or "Change contact details" after the deadline. Both open `/e/:eventSlug/register` on the registration as it stands (`RegistrationFormSpec.current`, people with their IDs).
- **Saving:** "Save changes" goes through `MemberCalls.updateRegistration`, then "Your changes are saved". Edit mode keeps no drafts.
- **After the deadline (Req 35, B-13):** the form is Contact and Review, with "Registration has closed, so only your contact details can change now…" and the organizer's contact line.
- **No room (Req 32a):** the server's message, "There's no room to add more people. Please contact the organizer.", shows above the form.
- **Stay (B-02):** a day, then its time, in the event's zone. A day alone still arrives at its start and leaves at its end.
- **Sessions (B-03):** "Sessions you'll attend" lists the sessions everyone attends as switches; turning one off sets `optOuts`. The review lists "Not attending".
- **Contact line:** Registration settings get "Organizer contact" (`contactLine`, English and Gujarati). The closed event page and the closed form show it.
- **Strings:** English and Gujarati (ARB).
- **Acceptance:**
  - backend B-03 (Jaya's breakfast opt-out), B-06 (Meera edits; counts and log), B-13 (closed: new registrations and changes refused, contact details still change);
  - `scenarios.json`: B-02 and B-03 are PASS and finished. B-06 and B-13 are PARTIAL until #249's committee screens. The report is regenerated.
- CLAUDE.md: edits.

## Tests

- **Model:** editing data, IDs and opt-outs sent and kept in drafts, the contact-only steps.
- **Journeys:**
  - B-06 from my registration through Save changes;
  - B-02 and B-03 (time kept, breakfast switched off);
  - no room;
  - B-13 contact-only with the contact line;
  - closed to someone not registered.
  - Settings: the contact line saves.
- `flutter analyze`, `custom_lint`: no issues. `flutter test`: 1,879 passed. `npm test`: 1,622 passed. cspell clean.
- Acceptance: `check_finished.py` reports 69 finished scenarios green.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
