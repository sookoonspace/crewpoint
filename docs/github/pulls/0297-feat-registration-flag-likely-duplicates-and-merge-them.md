# Pull request #297: feat(registration): flag likely duplicates and merge them

- **State:** merged
- **Opened:** 2026-11-29 by sookoonspace
- **Closed:** 2026-11-29
- **Merged:** 2026-11-29
- **Branch:** `feat/registration-duplicates-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/297

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #250 (server). The committee's screens follow in their own PR.

## What

- **The matcher** (`duplicates.ts`, pure, built test-first with `duplicate_cases.json`):
  - names normalised (case, spacing and accents ignored);
  - each person gets hashed match keys: name with birth date, and name with the group contact's email and with their phone.
  - Two people match when they share a key (Req 38).
- **Flagging** (`flagDuplicates`, after every submit and "complete your registration"):
  - looks the keys up in `duplicateKeys/{key}`, then adds its own;
  - a match with another live registration opens `duplicatePairs/{a__b}` with the people matched, adds each to the other's `duplicateOf`, and sets `possibleDuplicate` on both groups' people;
  - the registration always goes in and the submitter is never told; a failure here is logged and never fails the submit;
  - keys and pairs have no client access, and the people flag is locked by rules.
- **`getDuplicates`** (`registrations.manage`): open pairs side by side (group, status, contact, people by name and age band), and the matched people. Never birth dates or contact details.
- **`clearDuplicate`**: "Not a duplicate" closes the pair for good, so the same match never reopens it (Req 41).
- **`mergeRegistrations`** (`keepId`, `mergeId`, `same`; Req 39, 40, 42):
  - new people move into the kept group;
  - matched people stay once, their blank answers, private details, waiver versions and stay filled from the other;
  - the other registration is `cancelled` as `merged` with `mergedInto`;
  - places move in the tally, counts are recalculated at once, and freed places are offered;
  - both change logs record it, with `financeNote` when the other had a payment, for 2B;
  - the other contact and adults lose what registering gave them, unless the kept group still gives it (B-11).
- Rules and the role matrix are updated. CLAUDE.md is updated, including that edits through `updateRegistration` aren't checked again.

## Tests

- `duplicates.test.ts` (13 cases): normalising, keys, and matches.
- `duplicateFlags.test.ts` (5):
  - flagging on both sides without telling the submitter;
  - the side-by-side list without private data, and its permission;
  - clearing for good;
  - the merge: people moved, kept once, blanks filled, tally 4 to 3, counts, access taken back, logs, and the refusals;
  - the finance note.
- **B-11** acceptance test passes; it's recorded as PARTIAL until the committee's screen, and the fee check waits for 2B payments.
- `npm test`: 1,759 passed in 102 suites. The report is regenerated: 72 finished scenarios are green.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
