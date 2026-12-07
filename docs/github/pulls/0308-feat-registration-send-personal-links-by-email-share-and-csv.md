# Pull request #308: feat(registration): send personal links by email, share and CSV

- **State:** merged
- **Opened:** 2026-12-06 by sookoonspace
- **Closed:** 2026-12-06
- **Merged:** 2026-12-06
- **Branch:** `feat/rsvp-link-delivery`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/308

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Getting personal RSVP links to guests (Spec #233 Req 13b, 50, 52).

**Server** (`functions/src/registration/rsvpDelivery.ts`, all `registrations.manage`)
- `createRsvpLinks`: a link for every group with people that has none and didn't register through the form. Groups with a link keep it. Link creation is now one shared `ensureLink`, also used by `manageRsvpLink`.
- `listRsvpLinks`: each linked group with its state (Not sent, Sent, Opened, Answered), link and contact. Emails and phones are included only with `participants.readPrivate`.
- `sendRsvpInvitations`: the `rsvpInvitation` email (event, date, a button to the link) goes to one group (again on request; `noLink`, `noEmail`) or to every group with an email that hasn't been sent one.
- `remindRsvp`: "Remind those who haven't answered" emails every unanswered party (WE-02).
- Emails go in the event's first language (English and Gujarati templates). A template can now carry a `button`. No SMS.

**App**
- The Registration summary shows Personal links by state. Each state opens `registration/links` filtered to it.
- The links screen offers filter chips, Create links for all invited groups, Email invitations and Remind (both ask first), and Export CSV.
- A group's link sheet adds Share, QR code and Email invitation, and shows the state with an icon and colour.
- Summary counts now say "1 group" (the event's singular word), not "1 groups".

**Tests**
- Backend: `test/registration/rsvpDelivery.test.ts`.
- Acceptance: WE-02 in `test_acceptance/rsvp.test.ts`, added to finished scenarios.
- App: `test/journeys/rsvp_links_journey_test.dart` (includes 320 px, 200% text, dark mode) and model unit tests.
- Local runs: `flutter analyze`, `custom_lint`, the full `flutter test`, `npm run build`, the full `npm test` (1,848) and the finished-scenario gate are all green.

No new security rules or indexes. Deploying needs functions, then Hosting.

Closes #253

🤖 Generated with [Claude Code](https://claude.com/claude-code)
