# Pull request #296: feat(registration): send a complete-your-registration link

- **State:** merged
- **Opened:** 2026-11-28 by sookoonspace
- **Closed:** 2026-11-29
- **Merged:** 2026-11-29
- **Branch:** `feat/complete-registration-link`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/296

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #249. The last part, after #294 (server) and #295 (screens): the "complete your registration" link (Req 5, 66).

## What

- **`sendCompletionLink`** (`registrations.manage`), for a group the organizer added by hand or by import:
  - makes a `draft` registration with the group's ID, no contact, and `completion: {email, by, at}`. There's one per group; sending again replaces the address;
  - emails the new `registrationComplete` template (English and Gujarati) with `/e/{slug}/register?complete={id}`;
  - refuses a bad email (`invalidEmail`), a group already registered (`alreadyRegistered`), and an event without a link name (`noLink`).
- **Opening the link:** `getRegistrationForm` with `complete` checks that the signed-in email is **verified** and is the address the link went to. Otherwise it refuses with `completionEmail`, or `completionUsed` / `completionNotFound`. It returns the group's people as `current`, with `completing: true`.
- **Submitting:** `submitRegistration` with `completeRegistrationId`:
  - the form's people with an `id` must belong to the group; they're updated, and new people are added;
  - the group's other people stay and join the registration too;
  - it's placed like any submission (submitted, pending or waitlisted);
  - the caller becomes the contact and a linked adult (a member once submitted), and the confirmation is sent;
  - a repeat with the same `submissionId` returns the first result.
- **App:**
  - the register route passes `?complete=` through sign-in to the form, which starts from the group's people with a new submission ID and no drafts;
  - each refusal has its own message ("Sign in with the email this link was sent to", "Already registered", "This link no longer works");
  - on the organizer's side, **See registration** on the group sheet now opens for every group. One with no registration shows a form to email the link.
- CLAUDE.md is updated.

## Tests

- `completion.test.ts` (4):
  - sending: permission, a bad email, one link per group, an already registered group;
  - the form's email check, verified and matching, with the group's people;
  - submitting into the existing group: people updated and added, the one not on the form kept and attached, contact, member, places and confirmation, a repeat, a second use refused;
  - a full event waitlisting the completed group, and a stranger's person ID refused.
- Journeys:
  - the link opening the organizer's people and submitting them with their IDs and `completeRegistrationId`;
  - a link opened with another email;
  - the organizer sending the link, with the email checked.
- `flutter test`: 1,947 passed. `npm test`: 1,729 passed. `flutter analyze`, `dart run custom_lint`, cspell and the naming guardrail pass.

**Deploy:** functions (the new `sendCompletionLink`, and changes to `getRegistrationForm` and `submitRegistration`), then Hosting.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
