# Pull request #287: feat(registration): keep photo consent and the photographer's list

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/photo-consent-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/287

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #247 (server). The app part comes next and closes #247.

## What

- **Photo and video consent** per person: the form sends `photoConsent` (true or false; left out means not answered), kept in the person's `private/details`. For a child, the guardian filling in the form answers. Rules allow only a boolean there.
- **`photoConsent.read`** joins the catalogue (34 permissions) and the app's list and labels. Owner, Co-owner and Admin hold it. The Convention template (version 3) adds a **Photographer** role with only `photoConsent.read` and `group.readOwn`.
- **The list**, `events/{id}/photoConsent/current`:
  - holds only confirmed people who said **no** or **haven't answered**, each with name, group name and age band;
  - readable only with `photoConsent.read`, written only by the server;
  - kept up to date by three triggers (a person added, renamed, moved or cancelled; an answer changed; a group renamed);
  - built whole on its first change, so people who never answered are on it.
- **Counts** add `photoConsent: {yes, no, unanswered}` from that one document when it exists. They never read private details for it, so S-08's cost grows by one read whatever the event's size.
- **Fix (#242's private answers):** registration wrote private answers at the top of `private/details`, but the app, the rules and Counts read them from `fields`. As a result:
  - private registration answers didn't show on the person form and weren't counted;
  - an organizer editing that person could wipe them, or be refused.
  - They now sit under `fields` for people and groups. Registration has never been deployed, so there's nothing to move. A new test proves a private choice answered while registering is counted.
- Ticks #246 in the local Work Items copy; CLAUDE.md is updated.

## Tests

- `photoConsent.test.ts` (5):
  - what's listed: yes is left off, no and unanswered are on, with only those three fields;
  - building the list, including when the first change builds it whole;
  - a guardian changing an answer, through the trigger, and back;
  - Counts' totals.
- Role matrix: only holders of `photoConsent.read` read the list, and nobody writes it. A Photographer with only that permission reads the list but not the roster, a person or private details. A photo answer must be yes or no.
- **Z-02** acceptance test: per-person answers, a child's by the guardian, kept privately; the list follows a change. It's recorded as PARTIAL until the form question and the Photo consent screen land.
- S-08's expected reads include the list (+1). All 71 finished scenarios are green, and the same 11 planned gaps fail as on main.
- `npm test`: 1,682 passed. `flutter analyze`: no issues. `flutter test`: the permission count test is updated to 34.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
