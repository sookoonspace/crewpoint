# Pull request #127: feat(events): add confirmed ownership transfer

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/ownership-transfer`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/127

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #69 (Stage 1.4 co-owners and transfer), part 1 of 2: the backend. The Transfer screen follows in part 2.

## What
These follow the owner's decisions on #69:
- **`offerOwnership`:** the Owner offers ownership to anyone else in the event, whatever their role. The offer lives in `events/{id}/ownership/offer`, and a new offer replaces the old one. Nothing changes until it's accepted.
- **`acceptOwnership`:** only the person offered can accept. In one transaction:
  - They become Owner. Their other roles, such as Scorer, and their crews stay.
  - The old owner becomes a Co-owner, so there is always exactly one Owner.
  - `creatorId` and `organizerId` move to the new owner, and `adminIds` stays in step.
  - Returning ownership is just another offer.
- **`cancelOwnershipOffer`:** the Owner withdraws the offer, or the person offered declines it.
- **Account deletion (Req 14b):** the next owner is now a Co-owner, or else the longest-standing Admin, or else the longest-standing member, by `joinedAt`. Before, it was any `event.manage` holder, or else the first member. A pending offer from or to the person leaving is cleared.
- **Leaving after a transfer (Req 17):** once the old owner is a Co-owner, they can leave. A test covers this.
- **Rules:** members can read the offer, and nobody writes it directly. `creatorId` was already protected.
- **Docs:** the registry and CLAUDE.md are updated, and the local copy of the Work Items ticks #68.

## Tests
- `ownership.test.ts` (13), plus succession tests in `deletionCompleteness.test.ts` (4) and a rules test.
- Acceptance tests for WE-07, WE-10, GAP-WED-32 and GAP-ANY-31 pass.
- `npm test`: 621 passed.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
