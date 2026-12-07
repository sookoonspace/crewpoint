# Pull request #292: feat(registration): show unconfirmed registrations on home

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/home-waiting-registrations`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/292

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Shows registrations that aren't confirmed yet on home, as the owner asked after testing on dev.

## Why

Home's "My events" lists events you're a **member** of. A waitlisted or pending group isn't a member yet (Req 60), so someone on a waitlist saw nothing on home, even though they'd registered.

## What

- **`getMyWaitingRegistrations`** (new callable, signed in) returns the caller's own registrations, as contact, that are `waitlisted` or `pending`. For each:
  - the event's ID, link name, title, dates and time zone;
  - the waitlist number and any open offer's expiry.
  - Ended and archived events are left out, and it reads through a collection-group query on `registrations.contactUid`.
  - **Needs the new field override in `firestore.indexes.json` deployed before the function is used.**
- **Home**, under Upcoming, adds **Not confirmed yet**:
  - each event with its date and where the group stands, shown with an icon and colour: "On the waitlist, number 1", "Pending review" or "A place is available";
  - tapping one opens my registration, where an offer is accepted;
  - events home already lists are left out (an Admin who registered, say), so is Past;
  - if loading fails, the section is left out and the error logged, so home's events still show.
- **Refreshes**: submitting a registration and answering an offer refresh it; once accepted, the event moves to Upcoming like any other.
- **Strings** are in English and Gujarati, using the approved word for Pending review (સમીક્ષા બાકી). CLAUDE.md is updated.

## Tests

- Functions (`offers.test.ts`): waitlisted with its number, an open offer appearing, gone once accepted, and gone when the event ends.
- Home (`dashboard_screen_test.dart`, 3):
  - all three states, replacing the empty state;
  - an event I'm already in, and the Past filter, leave it out;
  - 320 px with 200% text.
- `flutter test`: 1,928 passed. `npm test`: 1,709 passed. `flutter analyze`, `dart run custom_lint`, cspell and the naming guardrail pass.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
