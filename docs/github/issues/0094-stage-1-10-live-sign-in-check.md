# Issue #94: Stage 1.10: Live sign-in check

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-17
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/94

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Run a live check of Google and Apple sign-in on real devices or simulators, including linking. This needs a person.

## Required context
- `docs/account-linking-behavior.md`, `docs/google-sign-in-web-setup.md`, and `docs/apple-sign-in-web-setup.md`.
- Live checks are deliberate, use throwaway data, and are never run on prod (L12).

## Acceptance criteria
- [x] Google and Apple sign-in are checked live on real devices or simulators.
- [x] Linking to a participant through a verified email is checked live.
- [x] Results are recorded as manual results for L-01 and L-02 in the acceptance report.
- [x] Manual results for scenarios L-01, L-02 are recorded. A scenario shared with another Work Item is finished when all of its parts are.

## Covers
- Requirements: 71
- Testing Strategy: 6
- Scenarios: L-01, L-02
- Interview Ledger: L12

## Blocked by
- #78 Stage 1.6: Account linking and deletion of participant data

## Comments

### sookoonspace on 2026-11-17

Live check on crewpoint-dev, Nov 17, 2026 (#178):
- **Google (L-01): PASS.** Signed in on the iOS simulator and the dev website as westerninnhamilton@gmail.com. Google was added to its existing password account.
- **Linking: checked.** Linked by verified email twice: a new Participant (westerninnhamilton), and the owner (derodian, Google on the simulator) keeping the Owner role. Signing in again on web linked nothing new.
- **Apple (L-02): waiting.** The Apple ID for derodian@gmail.com is locked. To finish, sign in with Apple on the iOS simulator and choose Share My Email; no test data is needed.

The throwaway event was deleted. This issue stays open for the Apple step.
