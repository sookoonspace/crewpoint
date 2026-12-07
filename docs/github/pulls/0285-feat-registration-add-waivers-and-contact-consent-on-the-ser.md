# Pull request #285: feat(registration): add waivers and contact consent on the server

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/waivers-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/285

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #246 (server). The app part comes next as its own PR, which closes #246.

## What

- **Waivers** in `waivers/{waiverId}`:
  - `title` and `text` (English, optional Gujarati), `version`, `appliesTo` (everyone, a category, or a session's sign-ups), `required` and `requireLatest`.
  - Saved only by `saveWaiver` (`event.manage`). Every version is kept in `versions/{n}`; a changed title or text is a new version, settings alone are not.
  - They apply when the registration's `waivers` block is on.
- **Pure rules**, `waiverApplies` and `acceptanceStatus`: an earlier version still counts unless the organizer requires the latest. They exist in TS and Dart and run the shared `functions/test/fixtures/waiver_cases.json`.
- **Acceptances** are written only by the server, in `participants/{id}/private/waivers`, and never edited: version, time, who, and as `self`, `guardian` (for a child) or `onBehalf`.
  - The person record carries `waiverVersions`, `missingWaivers` and `waiversMissing` for the Missing waiver list.
  - Rules lock all of these from clients.
- **Submit and edit:** form people send `acceptWaivers`. A required waiver still missing is refused as `invalid` with `people[i].waivers` problems (Req 29).
- **`acceptWaivers`**: the group's linked adults accept later, including after the deadline; not on a cancelled registration (W-06).
- **`sendWaiverReminders`** (`registrations.manage`) queues the new `waiverMissing` email (en and gu) to each registration's contact (Req 52, 65).
- **Consent** to announcements by email and SMS is stored as `consent` on the registration, for Stage 3 (Req 31).
- **Form and my registration:** `getRegistrationForm` returns `waivers` and current people's `waiverVersions`; `getMyRegistration` returns `waivers` and each person's `id` and `missingWaivers`.
- Rules, the role matrix and CLAUDE.md are updated.

## Tests

- `waivers.test.ts` (10 shared cases) and `waivers_test.dart` (the same cases in Dart).
- `waiverCallables.test.ts` (7):
  - versions;
  - a required waiver blocking Submit;
  - acceptance as self and as guardian;
  - accepting after the deadline;
  - a new required version putting people back on the list;
  - the reminder email;
  - consent;
  - what the form and my registration return.
- Role matrix: waivers are readable by everyone in the event; no role writes waivers, versions or acceptances, or the person's waiver fields.
- Acceptance tests **W-05**, **W-06** and **Z-03** (placeholder text) pass. They're recorded as PARTIAL: the form's waiver step and the People filter come with the app part, and W-06's boarding check is Stage 5. The report is regenerated; the same 11 planned gaps fail as on main, and all 69 finished scenarios are green.
- `npm test`: 1,659 tests in 96 suites; two Stage 1 suites (`moneyPrivacy`, `backfillMemberCount`) failed once under load and passed when run alone. `flutter analyze`: no issues.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
