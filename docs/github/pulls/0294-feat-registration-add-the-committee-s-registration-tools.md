# Pull request #294: feat(registration): add the committee's registration tools

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/registration-committee-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/294

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #249 (server). The app screens and the "complete your registration" link follow in their own PRs.

## What

All in `functions/src/registration/committee.ts`, each needing `registrations.manage`, and all working at any time, after the deadline too (Req 37).

- **`getRegistrationSummary`** (Req 64, 4a): groups and people by status (submitted, pending review, waitlisted, cancelled, and drafts as groups), through count and sum aggregations. It also returns capacity, places used and held, the deadline, whether review is on, and the link name.
- **`manageRegistration`**:
  - **approve**: pending to submitted, with membership and the confirmation;
  - **waitlist**: submitted or pending to waitlisted at the end of the queue, freeing the places (offered onward at once) and taking back what registering gave;
  - **reinstate**: cancelled or waitlisted to submitted, using up any open offer.
  - Going past capacity is refused with `overCapacity` and how many over, unless `confirmOverCapacity` is set (B-12).
  - A registration in the wrong state is `wrongStatus`. Each change is logged.
  - Cancelling stays `cancelRegistration` with a `registrationId`.
- **`resendConfirmation`**: the confirmation, or the waitlist number, again. Refused for drafts and cancelled registrations, or with `noContact` when there's no address.
- **`sendClosingReminder`** (Req 52): the new `registrationClosing` email (English and Gujarati) to the contact of each draft not yet sent, with the deadline in the event's zone and a link to finish.
- **`getGroupRegistration`** (Req 66), for a group's detail:
  - status, number, open offer, sent date and cancel reason;
  - the change log, newest first;
  - the contact and linked adults by name (the contact's email only with `participants.readPrivate`);
  - each person's accepted waivers.
  - It returns no registration for a group added by hand.
- **Roster export** (Req 68): new Registration (or "Added by organizer"), Contact, Submitted and Waivers columns. Cancelled registrations are left out (B-16).
- CLAUDE.md is updated.

## Tests

- `committee.test.ts` (8): the summary and its permission, approve, waitlist offering onward, the over-capacity refusal and confirm, reinstating after the deadline, resend, the closing reminder, and a group's details with and without private access.
- `exportAndFreeze.test.ts`: the new columns, and cancelled people left out.
- Acceptance **B-12**: an admin is warned past capacity, then confirms.
- Acceptance **B-16**: a cancelled family is left out of counts, the waterpark count, the waiver and closing reminders and the export, and shows as cancelled on the summary. It's PARTIAL until People's status filter and tags land in the app part.
- `npm test`: 1,718 passed. The report is regenerated: 72 finished scenarios are green, and the same 11 planned gaps fail.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
