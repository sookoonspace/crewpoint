# Pull request #305: feat(registration): personal RSVP links with yes, no and maybe

- **State:** merged
- **Opened:** 2026-12-04 by sookoonspace
- **Closed:** 2026-12-04
- **Merged:** 2026-12-04
- **Branch:** `feat/rsvp-links`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/305

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #252

## What this adds

**For guests (`/r/<link>`, no account or app needed)**
- The page lists the party's invited guests by name. Each one is **Yes**, **No** or **Maybe**, and one person can answer for everyone.
- Guests answering Yes or Maybe are asked the event's questions, such as a meal choice. Required questions are only required for Yes.
- Guests can add **extra guests** up to the group's allowance, which defaults to the event's number. They can give a name, or leave it blank to save the guest as "Guest of Anil".
- Answers can be changed until the deadline. After it, the page shows the answers read-only, with the organizer's contact line.
- A wrong, replaced or turned-off link says only "This invitation is no longer valid". Too many opens or saves asks the guest to try again in a few minutes.

**For the committee (`registrations.manage`)**
- The group sheet gets **Personal link**, where the committee can:
  - create the link and copy it;
  - replace it (the old link stops at once) or turn it off, both confirmed;
  - see whether it has been opened or answered;
  - set the group's extra guests.
- People gets a **Not answered** filter.
- Counts gets an **Answers** section: "42 coming, 6 maybe", plus said no and not answered.

**How it counts**
- Only Yes counts, in totals, meals, sessions and places.
- Maybe and not answered show as not yet confirmed. No counts nowhere.
- Invited guests are never put on the waitlist. When a party's Yes count drops, the freed places are offered to the waitlist.
- Links make nobody a member.

## How it works
- **Link storage.** Links are stored under `events/{id}/registrationLinks/{tokenHash}`, which clients can't read. The token itself is never stored: it is an HMAC of a random link ID, so the committee can read the link again while the database keeps only its hash.
- **Public calls.** `getRsvp` and `saveRsvp` need App Check. They are rate limited to about 60 opens a minute per address and 30 saves an hour per link.
- **The organizer's calls.** `getRsvpLink` and `manageRsvpLink` need `registrations.manage`.
- **What a save writes.** Saving keeps one registration per group (`kind: "rsvp"`). It mirrors `rsvp` onto each person; rules lock `rsvp` and `guestOf` from clients. It logs each change, moves `placesUsed` and updates the stats (`isConfirmed`, `notConfirmed.maybe` and `notAnswered`, and `rsvp` totals). The nightly recount counts only Yes.
- **Indexes.** A collection-group field override on `registrationLinks.tokenHash`, and a composite index on `rsvp` + `sortName` for the filter.

## Tests
- Pure rules, test first: `rsvp.test.ts` (answers, extras, allowance) and `stats.test.ts` (Yes only, Maybe apart).
- Backend (`rsvpLinks.test.ts`):
  - the link is 128 bits and stored hashed;
  - only the committee can make a link;
  - missing, wrong, replaced and turned-off links are refused;
  - a draft event is not open, and past the deadline answers can't change;
  - the rate limit;
  - Yes, Maybe, No and a plus-one, then changing answers.
- Role matrix: links are the server's alone, and `rsvp` is locked.
- Acceptance: PA-02, WE-01, WE-03, WE-05 and GAP-WED-13, now marked finished.
- App:
  - the model;
  - the link sheet;
  - the guest journey: Yes, Maybe, No, a plus-one, required questions, invalid link, rate limit, closed, not open, and 320 px at 200% text in dark mode in English and Gujarati;
  - the committee journey;
  - Counts.

Checks:
- `flutter analyze`: no issues.
- `custom_lint`: no issues.
- `flutter test`: 2006 passed.
- `npm run build`: passes.
- `npm test`: 106 suites, 1832 tests passed.
- cspell: clean.
- The Flutter acceptance run has the same 5 planned gaps as before (A-03, J-09, K-03, U-01/U-02, U-03), none on the finished list.

## Not in this PR
- **Sending links:** bulk creation, the invitation email, share sheet, QR, CSV, delivery tracking and reminders come next, with #253.
- **WE-04:** guests seeing only the sessions they're invited to already works through attendance. It isn't shown on the RSVP page.
- **Gujarati:** the Gujarati text is new, and the owner reviews it with #255.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
