# Pull request #128: feat(app): add the Transfer ownership screen

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/transfer-screen`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/128

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #69 (Stage 1.4 co-owners and transfer), part 2 of 2: the app. The backend went in with #127.

## What
- **Transfer ownership screen** (`transfer`):
  - **Owner:** picks anyone else in the event, confirms, then sees "Waiting for Sam to accept." and can withdraw. The confirmation says they become a Co-owner once it's accepted.
  - **Person offered:** "Olivia wants to make you the Owner", with Accept and Decline.
  - **Co-owners:** see who the Owner is, read-only.
  - **Everyone else:** sees the no-access page.
  - **States:** loading, error with retry, and "nobody else in the event yet". A failed offer keeps the person picked.
- **Entry points:**
  - A Transfer button on the members screen, shown only to the Owner.
  - A banner on the event dashboard, shown only to the person being offered ownership.
- **Messages:** a new result message replaces the earlier one, instead of queueing behind it.

## Acceptance
WE-07, WE-10, GAP-WED-32 and GAP-ANY-31 are added to the finished list. The gate passes locally with 28 finished scenarios.

## Tests
- **Robot journey** `transfer_journey_test.dart` (WE-10), at 375 px:
  1. Olivia offers ownership to Sam.
  2. Sam accepts on another device, and Olivia's screen changes live to Co-owner.
  3. Sam offers it back, and Olivia accepts on screen.
- **State tests:** for the Transfer screen, and for the banner showing only to the person offered.
- `flutter analyze` and `custom_lint` are clean, and `flutter test` passes 1,156.

## Not deployed
The role, crew and ownership functions (#121, #125, #127) and their rules aren't on dev yet. I'll ask before deploying.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
