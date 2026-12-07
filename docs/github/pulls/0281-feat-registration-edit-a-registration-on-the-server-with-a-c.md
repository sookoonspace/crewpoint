# Pull request #281: feat(registration): edit a registration on the server, with a change log

- **State:** merged
- **Opened:** 2026-11-26 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/registration-edits`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/281

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #244 (1 of 2: server). The app follows.

## What

- **`diffRegistration`** (`changeLog.ts`, pure, test-first): which fields changed between two snapshots, with the person and the values before and after. Lists compare as sets.
- **`updateRegistration`:** for the contact, or a linked adult through member `groupIds`, by slug. It takes the whole form with existing people's `id`.
  - **Before the deadline:** people added, removed or edited (names, birth dates, answers, arrival and departure **times**, sign-ups, meal **opt-outs**), group answers and contact details. Answer maps are replaced, so cleared or hidden answers go.
  - **No room (Req 32a):** adding people to a submitted or pending group without room is `failed-precondition` `noRoom`, "There's no room to add more people. Please contact the organizer.", and nothing changes. Removing people frees places. A waitlisted group holds none and may grow.
  - **After the deadline (Req 35, B-13):** contact details only; anything else is `closed`. Ended and archived events and cancelled registrations are `closed`.
  - **Log (Req 36, B-06):** each change goes in `changes/{id}` (`action: "edited"`, who, when, the fields). Private answers, birth dates and contact details are logged as `private: true` without values, because the log is read with `registrations.manage`, not `participants.readPrivate`.
- **`readForm`** (shared with the submit) takes each person's `id` and `optOuts`. Opt-outs must be sessions everyone attends, never by-sign-up or hidden ones (B-03). The submit writes them too.
- **`getRegistrationForm`:**
  - For someone registered (contact or linked adult) it returns `current`: people with IDs, their answers including their own private ones, times, sign-ups, opt-outs, group answers and contact details.
  - It returns `editable` (`all` before the deadline, `contact` after it), `attending` (the sessions a person may opt out of) and `contactLine`.
  - After the deadline it still opens for them, and stays `closed` for everyone else.
- **Settings:** `contactLine` (English and Gujarati), the organizer's contact line for closed pages, also in the public event view.

## Tests

- `changeLog.test.ts` (5).
- `updateRegistration.test.ts` (7):
  - B-06 edits with the log;
  - B-02 times and B-03 opt-outs, with a by-sign-up opt-out refused;
  - a linked adult may edit, a stranger may not;
  - no room; a waitlisted group growing;
  - B-13 after the deadline;
  - nothing changed, and refusals.
- Form callable editing data; settings and public view `contactLine`.
- `npm test`: 1,621 passed (93 suites). `flutter analyze`: no issues.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
