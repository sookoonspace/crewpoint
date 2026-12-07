# Pull request #275: feat(registration): submit a group's registration on the server

- **State:** merged
- **Opened:** 2026-11-26 by sookoonspace
- **Closed:** 2026-11-26
- **Merged:** 2026-11-26
- **Branch:** `feat/registration-submit-core`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/275

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #242 (1 of 3: server core). The form in the app and "my registration" follow.

## What

- **`submitRegistration`** (signed in, reached by slug, open events only):
  - idempotent by `submissionId`;
  - in one transaction with `registrationTally/current` (no count query), puts the whole group in (`submitted`, or `pending` with review on) or waitlists it with the next number (Req 25, 32, 32a, 33, TD 4);
  - writes `registrations/{id}` per TD 1 with a `changes` log, one group (caller in `adultUids`), and its people as Participants with the server's category and filter tags, private answers, birth dates and the contact's email and E.164 phone under `private/details` (Req 1, 2, 22);
  - mirrors `registrationId` and `registrationStatus` onto group and people (Req 4a);
  - makes a submitted contact a member with the registration role (Req 60);
  - queues `registrationConfirmation` or `registrationWaitlisted` (English and Gujarati) through the outbox (Req 52, N-01).
  - Refusals carry `details.reason`: `notOpen`, `closed`, `invitedOnly`, `noPeople`, `invalid` (with `problems`), `alreadyRegistered`.
- **Pure rules, test-first:**
  - `allocate` and `nextGroupThatFits` (whole groups, next group that fits).
  - `isShown` for conditions, and `signUpChoices`/`validSignUps` for either/or sessions (W-01). Both have Dart twins (`form_conditions.dart`, `session_choices.dart`) running the same fixtures.
- **Counts:** `computeStats` counts only confirmed people (added by hand, or `submitted`) and reports draft, pending and waitlisted apart in `notConfirmed` (Req 4a).
- **Rules:**
  - the contact, linked adults and `registrations.manage` read a registration; its change log needs `registrations.manage`; the tally has no client access;
  - clients can't set or change the mirrored fields, and only `registrations.manage` deletes a registered person.
  - Role matrix and a new rules test cover them.
- CLAUDE.md: the registration core.

## Tests

- New: `allocate` (8), conditions (12 server + 12 Dart), session choices (10 server + 8 Dart), `submitRegistration` (success, idempotent repeat, waitlist numbering, the two-submit race, review → pending, refusals, closed and invited events), registration rules (4), role matrix, confirmed counts.
- `npm test`: 1,588 passed (88 suites). `flutter analyze`: no issues. Gujarati spelling and naming guardrail tests pass.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
