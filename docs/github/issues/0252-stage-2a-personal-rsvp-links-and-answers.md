# Issue #252: Stage 2A: Personal RSVP links and answers

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-12-04
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/252

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
`/r/:token` personal links that need no account: hashed 128-bit tokens, rate limits and "no longer valid", Yes / No / Maybe per invited guest, extra guests, Maybe shown separately, turning a link off or replacing it, and the "Not answered" filter.

## Required context
- Spec #233 Req 13, 13a (links), 47–49, 62, 65 (Not answered); Technical Decision 1 (`registrationLinks/{tokenHash}`, `rsvp`).
- Router public-route rules from #240.

## Acceptance criteria
- [ ] Each invited group gets one link token (random, at least 128 bits) stored as `registrationLinks/{tokenHash}`; `/r/:token` needs no sign-in or onboarding and opens only that group (Req 13).
- [ ] The link callables accept visitors who aren't signed in, require App Check, and allow about 30 RSVP saves an hour per link ("Please try again in a few minutes" beyond); a missing, wrong or turned-off token shows "This invitation is no longer valid" (Req 13a).
- [ ] The page lists the group's invited guests by name; each is **Yes**, **No** or **Maybe**, with any questions the form asks; one person can answer for the party; answers change until the deadline (Req 47).
- [ ] Yes counts like submitted; Maybe shows separately ("42 coming, 6 maybe") and is not in meal or session counts; No stays on the guest list as declined (Req 48).
- [ ] Extra guests up to the group's allowance (0 by default), each by name or as "Guest of <name>", counting like invited guests (Req 49, WE-01).
- [ ] `registrations.manage` can turn a link off or replace it at any time; links create no member until the guest signs in and is linked (Req 62).
- [ ] People gains "Not answered" (Req 65).
- [ ] TDD for RSVP counts (yes, maybe, no, extras); backend tests for missing, wrong and turned-off tokens and the rate limit; robot journey: an RSVP with Yes, Maybe, a plus-one and a declined guest.
- [ ] Acceptance tests WE-01, WE-03 to WE-05, PA-02 and GAP-WED-13 named by ID (those this delivers).
- [ ] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [ ] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [ ] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 6
- Requirements: 13, 13a, 47, 48, 49, 62, 65
- Technical Decisions: 1
- Testing Strategy: 1, 2, 4, 6
- Interview Ledger: L5, L15, L21

## Blocked by
- #242
