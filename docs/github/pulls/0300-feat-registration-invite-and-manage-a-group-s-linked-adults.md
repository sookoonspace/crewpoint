# Pull request #300: feat(registration): invite and manage a group's linked adults

- **State:** merged
- **Opened:** 2026-11-29 by sookoonspace
- **Closed:** 2026-11-29
- **Merged:** 2026-11-29
- **Branch:** `feat/registration-linked-adults`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/300

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #251 (server half; the app screens come next).

**What it does**
- **Invite:** the contact, or any linked adult, invites another adult of their group by email or phone (`inviteGroupAdult`). Only people in their own registration who aren't children, are 18 or over on the event's first day (when the birth date is known) and have no account linked yet. An email invite is emailed (new `groupInvite` template in English and Gujarati, N-02); a phone invite returns the link for the app to share from the contact's own phone, since CrewPoint sends no SMS. Invites last 14 days, and sending again replaces the earlier one.
- **Accept:** `acceptGroupInvite` works only when the person signs in with the email or phone the invite was sent to (an email link, Google or Apple with that verified email, or a texted code). It links their person record, adds them to the group's adults and, for a submitted registration, makes them a member with the group's access, through the same membership helper as registering. Opening the link again is harmless.
- **Manage:** only the contact removes a linked adult (`removeGroupAdult`; the person stays in the group, the account no longer reaches it) or hands the contact role to one (`handOverContact`). A group always has exactly one contact. Each step is logged.
- **My registration** now also returns who's linked, who can be invited, and each person's newest invite.
- **Finding a caller's registration** is now one shared helper that also reads groups' `adultUids`, so a linked adult of a pending or waitlisted group (not a member yet) still reaches it. Five callables used their own copy before.
- Invites (`groupInvites`) have no client access in the rules, and the role matrix checks this.

**Tests**
- New pure tests (`adultInvites.test.ts`, 8) and callable tests on the emulators (`groupAdults.test.ts`, 11).
- Acceptance tests L-05 and N-02, named by ID. Both are marked partial until the app half lands; the test report changes only on those two lines and its totals.
- `npm run build` passes; all 104 suites and 1,793 tests pass under the emulators. The naming guardrail passes.

Not deployed.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
