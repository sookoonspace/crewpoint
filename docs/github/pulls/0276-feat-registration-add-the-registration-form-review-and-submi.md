# Pull request #276: feat(registration): add the registration form, review and submit

- **State:** closed
- **Opened:** 2026-11-26 by sookoonspace
- **Closed:** 2026-11-26
- **Branch:** `feat/registration-form`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/276

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #242 (2 of 3: the form). Stacked on #275; merge that first and this one retargets to main.

## What

**Server**
- **`getRegistrationForm`:** for a signed-in visitor, by slug. It returns the dates, time zone, blocks, sections with only their questions, conditions, categories, the session choices (either/or grouped) and the caller's registration.
- **Shared `checkOpen`:** the form and the submit now use the same checks, so they always agree.
- **`submitRegistration`:** reads group questions (`groupAnswers`) into the group's `fields`, `filterTags` and private details. It asks only questions that are in a section, as the form does, so a required question left out of every section can't block registration.

**App** (`/e/:eventSlug/register`, behind the sign-in gate, replacing the placeholder):
- **Steps:**
  - People: names and birth dates or ages; a group name in the event's word only with two or more people (Req 2).
  - Each section: group questions once, person questions per person through `AnswerInput`, with conditions applied (Req 16–18).
  - Stay: days in the event's zone.
  - Sessions: a switch, or one choice for sessions at the same time (W-01).
  - Contact.
- **Review** with Edit per step, then **Submit**, then the result: "You're registered", "Sent for review" or "You're on the waitlist, number N" (Req 20, 25, 33). Someone already registered is sent to their registration.
- **Checks on Submit:** problems show beside each field with a count at the top, and nothing is sent until they're fixed (Req 21). One `submissionId` per form, so a double tap is one submission (Req 25). No fee anywhere (Req 7).
- **Pure model:** `RegistrationFormSpec`, `RegistrationDraft`, `FormProblem` (`domain/registration_form.dart`).
- **Strings:** `RegisterFormStrings`, in English and Gujarati (ARB, approved terms).

## Tests

- **Server:** `getRegistrationForm` (form contents, existing registration, refusals); submit with group answers, a required group question, and a required question in no section.
- **Model** (9): steps, categories, problems, what's sent.
- **Journeys** (`registration_journey_test`, `RegistrationRobot`):
  - a family registers from the event page with an email link through every step, review and Edit, to the confirmation (User Story 1);
  - problems on Submit; a group of one; a full event waitlists the group; already registered;
  - 320 px at 200% text in dark mode, in English and Gujarati.
- **Light sign-in journeys:** now land on the form.
- `flutter analyze`, `custom_lint`: no issues. `flutter test`: 1,856 passed. `npm run build` passes.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Comments

### sookoonspace on 2026-11-26

Closed by GitHub when its stacked base branch was deleted after #275 merged. Continued in #277 (same commit, rebased onto main).
