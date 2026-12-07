# Pull request #295: feat(registration): add the committee's registration screens

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/registration-committee-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/295

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #249 (app). The server part was #294. The "complete your registration" link follows in its own PR, which finishes #249.

## What

- **Registration summary** (`registration`, hub entry for `registrations.manage`):
  - each status with its groups and people, shown with an icon and colour. A status opens People filtered to it; Waitlisted opens the Waitlist; drafts have no people to list;
  - the not-yet-confirmed totals (Req 4a);
  - places used and held, with the over-capacity note;
  - the deadline in the event's zone;
  - the public link with its QR code, Copy and Share;
  - shortcuts to the Waitlist, Missing waiver and Registration settings;
  - the **closing reminder** (asks first, then reports how many were sent).
- **People** (Req 65):
  - each row names its registration status in the subtitle, with a coloured status icon;
  - with `registrations.manage`, a **Registration** filter for one status. It replaces the other filters, so one new index serves it (`registrationStatus`, `sortName`).
- **A group's registration** (`people/registration/:groupId`, from the group sheet's **See registration**; Req 66, 37):
  - status, number or offer, and when it was sent;
  - the contact (email only for those who may read private details) and linked adults;
  - each person's accepted waivers, and who is missing one;
  - the change log.
  - Actions: **Approve**, **Move to waitlist**, **Reinstate**, **Resend confirmation** and **Cancel registration** (confirmed). Reinstating past capacity asks "Go over capacity?" and goes ahead only once confirmed (B-12).
  - A group added by hand says it has no registration.
- `ParticipantModel` and `GroupModel` read the mirrored `registrationStatus` and never write it.
- Strings are in English and Gujarati (ARB, using the approved status words). CLAUDE.md is updated.

## Tests

- `committee_journey_test.dart` (13):
  - the summary's counts, totals, places, deadline and link;
  - a status opening People filtered;
  - the closing reminder;
  - over capacity;
  - access and the hub entry;
  - the summary at 320 px with 200% text in dark mode, in English and Gujarati;
  - People's row status and filter;
  - a group's registration from the group sheet;
  - approve, resend and cancel;
  - reinstate past capacity;
  - a group added by hand;
  - the group's registration at 320 px with 200% text.
- Domain (`committee_test.dart`): totals, over capacity, and which actions each status allows.
- `flutter test`: 1,945 passed. `flutter analyze`, `dart run custom_lint`, cspell and the naming guardrail pass.
- **B-16** stays PARTIAL: People still lists cancelled people for the committee, tagged and filterable, and drawings are a later stage. The report is regenerated: 72 finished scenarios are green.

**Deploy:** needs the new index (`firestore:indexes`) and Hosting.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
