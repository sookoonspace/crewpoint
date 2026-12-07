# Pull request #286: feat(registration): accept waivers in the app and ask consent

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/waivers-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/286

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #246. The app half; the server half was #285.

## What

- **Registration settings → Waivers:** lists the event's waivers (version, who they apply to, required or optional). Each row opens the waiver page, `settings/registration/waivers/:waiverId` (`new` to add):
  - title and text in English and Gujarati;
  - applies to everyone, one category, or a session's sign-ups (in the event's own words);
  - required to register;
  - ask again after a change.
  - Saves through `saveWaiver`; changing the text makes a new version.
- **The form's Waivers step**, after Sessions:
  - each waiver that applies, with "Read the waiver" and a switch per person ("I accept for…", or "I accept as … parent or guardian" for a child);
  - Submit goes back to it while a required waiver isn't accepted;
  - the review lists each person's waivers as Accepted or Not accepted yet.
  - Drafts keep acceptances.
- **Consent** (Req 31): the contact step asks once, apart from essential messages, for announcements by email and by SMS. It's sent as `consent` and isn't asked again when editing.
- **My registration:** "Waivers to accept" lists what each person still misses, with Accept through `acceptWaivers`. It works after the deadline too (W-06).
- **People:** a Missing waiver filter when the event has waivers. It replaces the other filters, so one new index (`waiversMissing`, `sortName`) serves it. With `registrations.manage`, an Email reminders button (confirmed) calls `sendWaiverReminders`.
- **Server, small:** `getMyRegistration` also says whether each person is a child. The reminder email's Gujarati now uses the approved word for Waiver (સંમતિપત્ર).
- **Strings:** new strings are in English and Gujarati in the ARB files; People's three are still English-only, like the rest of that group.
- **Records:** CLAUDE.md is updated. W-05 and Z-03 are PASS and on the finished list; W-06 stays PARTIAL until the Stage 5 boarding check. The report is regenerated (39 PASS, 71 finished scenarios green).

## Tests

- Domain (`registration_form_test.dart`, 6 new):
  - the step's place;
  - who a waiver applies to;
  - earlier versions;
  - required waivers as problems;
  - what's sent;
  - drafts.
- Journeys:
  - **W-05/Z-03**, the form end to end: guardian wording, the text behind Read, Submit blocked, then the payload with acceptances and consent;
  - someone not signed up is asked nothing;
  - **W-06** accepting from my registration;
  - the waiver step at 320 px with 200% text in dark mode (English and Gujarati);
  - the organizer adding a waiver, with checks, then a second version;
  - People's Missing waiver filter and reminders.
- `flutter analyze` and `dart run custom_lint`: no issues. `flutter test`: 1,902 passed. The naming guardrail and cspell pass, and the touched functions tests pass.

## Not included

- The waiver text: placeholders stand in until the owner provides it.
- Deleting a waiver.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
