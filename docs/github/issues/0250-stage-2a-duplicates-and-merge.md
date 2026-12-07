# Issue #250: Stage 2A: Duplicates and merge

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-29
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/250

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
Flag likely duplicates on submit without telling the submitter, list them for the committee, merge side by side, clear a pair with "Not a duplicate", and note any payment for finance.

## Required context
- Spec #233 Req 38–42, 65 (Possible duplicates); B-11.
- Group detail and People filters from #249.

## Acceptance criteria
- [x] On submit the server flags a likely duplicate: normalised name (case, spacing, accents ignored) and birth date match, or normalised name and the group's contact email or phone match; the registration still goes in and the submitter is never told (Req 38). Pure matcher built TDD.
- [x] People gains "Possible duplicates"; `registrations.manage` opens two groups side by side, chooses which to keep and which people are the same, and merges (Req 39).
- [x] A merge moves new people into the kept group, keeps matched people once (filling blank answers), marks the other registration `cancelled` as merged, updates counts at once, logs the merge, and removes the duplicate contact's access unless they are an adult in the kept group (Req 40, B-11).
- [x] "Not a duplicate" clears the flag for that pair for good (Req 41); a merged-away payment is noted for finance (Req 42).
- [x] Robot journey: the committee merges a flagged duplicate; backend tests for the merge transaction.
- [x] Acceptance tests B-08 and B-11 named by ID. B-08 (directory opt-in) is not planned for 2A, by the owner's decision on Nov 29, 2026, and is recorded as NOT BUILT in `scenarios.json` (#299).
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `cd functions && npm run build` and `npm test` pass on the `demo-crewpoint` emulators; every new callable is exported from `functions/src/index.ts` (`appCallables.test.ts`) and every new restricted path joins `roleMatrix.test.ts`.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 11
- Requirements: 38, 39, 40, 41, 42, 65
- Testing Strategy: 1, 2, 4, 6
- Interview Ledger: L10

## Blocked by
- #249

## Comments

### sookoonspace on 2026-11-29

Done: server in #297, app in #298, B-08 recorded as not planned for 2A in #299. Not deployed to dev yet.
