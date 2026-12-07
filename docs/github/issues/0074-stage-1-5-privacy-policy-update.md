# Issue #74: Stage 1.5: Privacy policy update

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-08
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/74

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Update the privacy policy for children and for Canada, regenerate the hosted pages, and record the lawyer approval TODO.

## Required context
- `assets/legal/privacy-policy.md` and `scripts/build_legal_html.dart`.
- The policy says CrewPoint is for ages 13 and up, while events register young children.
- Open Question 3: the owner arranges the lawyer before prod. This does not block development.

## Acceptance criteria
- [x] `assets/legal/privacy-policy.md` is updated for children and for Canada.
- [x] Hosted pages are regenerated.
- [x] `ai_specs/todo.md` has this TODO: a lawyer must approve this policy before the platform work in this spec moves to prod, including the migration in Req 34.
- [x] Development and testing on dev and stg carry on without waiting, and the operations work in 1.10 is not affected.
- [x] Tests for scenarios Z-01, Z-04 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.

## Covers
- Requirements: 39
- Scenarios: Z-01, Z-04
- Interview Ledger: L10, L16

## Blocked by
None - ready to start

## Comments

### sookoonspace on 2026-11-08

Done in #137.

- **Privacy policy 1.1, still a draft until counsel approves:** it covers children (no accounts, details entered only by a linked parent or guardian or a permitted organizer, age bands in reports, and parents' choices) and Canada (PIPEDA, Quebec's Law 25, storage in the United States, the OPC).
- **Brought up to date with Stage 1:** deletion, payment-handle visibility and the expense access setting.
- **For counsel:** four "Counsel to confirm…" notes list the open questions, including the minimum account age.
- **Lawyer TODO:** it is in `ai_specs/todo.md`. Dev and stg carry on.
- **Z-01 and Z-04:** the policy tests pass. Both scenarios also need the participant and deletion work in later items, so they stay off the finished list for now.
