# Pull request #278: feat(registration): show my registration, the note and confirmed counts

- **State:** merged
- **Opened:** 2026-11-26 by sookoonspace
- **Closed:** 2026-11-26
- **Merged:** 2026-11-26
- **Branch:** `feat/my-registration`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/278

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #242 (3 of 3, after #275 and #277).

## What

- **`getMyRegistration`** (signed in, by slug) is for the contact, or a linked adult through their member `groupIds`, and still works after the deadline (Req 35).
  - It returns the status, waitlist number, when it was sent, and the group's name and people (name and category only).
  - The after-registration note comes only for `submitted` registrations; from `laterNoteFrom`, the replacement note (`noteFor`; Req 19, B-07, B-15).
  - It never returns the event's ID.
- **"My registration"** (`/e/:eventSlug/registration`, behind the sign-in gate) replaces the placeholder (Req 9):
  - the status with icon and colour together, the waitlist number with what happens next, the people, and the organizer's note (in Gujarati when chosen and given);
  - with no registration, it offers Register. No fee anywhere (Req 7).
  - `MyRegistrationStrings` in English and Gujarati, with the approved status words.
- **Counts:** one line under the event's total for registrations not yet confirmed (groups, people; pending, waitlisted, drafts), only when there are any (Req 4a).
- **Acceptance:**
  - backend `registration.test.ts`: B-01, B-02, B-07, B-15, W-01, N-01;
  - Flutter `registration_test.dart`: B-09, Savita's path in Gujarati.
  - `scenarios.json`: B-01, B-07, W-01 and N-01 are PASS and finished. B-02, B-03, B-09 and B-15 are PARTIAL, with what's missing written down:
    - **B-02:** arrival is a day on the form, not a time.
    - **B-03:** meal opt-outs aren't on the form.
    - **B-09:** the organizer's own labels are English until #254.
    - **B-15:** hotel reminders and the sub-team list aren't built.
  - The report is regenerated.
- CLAUDE.md: my registration, Counts, acceptance.

## Tests

- **`getMyRegistration`** (5): contact, replacement note, waitlisted without note, linked adult and stranger, after the deadline and refusals.
- **Journeys:**
  - after Submit, status, people and note;
  - waitlisted with its number and no note;
  - none offers Register;
  - 320 px at 200% text in dark mode, in Gujarati;
  - Counts' not-yet-confirmed line.
- `flutter analyze`, `custom_lint`: no issues. `flutter test`: 1,862 passed. `npm test`: 1,599 passed (90 suites).
- Acceptance: `check_finished.py` reports 67 finished scenarios green. The only reds are the known planned gaps.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
