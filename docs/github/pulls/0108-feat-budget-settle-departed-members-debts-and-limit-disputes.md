# Pull request #108: feat(budget): settle departed members' debts and limit disputes

- **State:** merged
- **Opened:** 2026-11-04 by sookoonspace
- **Closed:** 2026-11-04
- **Merged:** 2026-11-04
- **Branch:** `feat/departed-debts-dispute-window`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/108

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Implements #57, part of Stage 1 (#44). Finishes FND-09 and FND-10.

- **Debts stay visible:** someone who has left shows as "(no longer in event)", never as a raw ID.
- **Settling for them:** anyone with `money.record` (owners and admins until #66) can record a payment to or from a departed person, after a confirmation. Others are told an organizer needs to do it.
- **Leaving:** warns about an outstanding balance, in either direction, and is not blocked. If expenses cannot load, leaving still works.
- **Disputes:** `settings.disputeWindowDays` (default 30) limits disputes, enforced in `disputeSettlement`. The sheet explains when the window has closed.

## Decisions worth a look
- **Departed means known to the event:** they must be on one of its expenses, including anonymised deleted people. A stranger with no history is still rejected.
- **Not for current members:** an admin cannot record a payment between two people still in the event.
- **Window start:** measured from the server's document creation time, which clients cannot change.
- **Whoever recorded a payment may dispute it**, so an admin can undo their own mistake. New field: `recordedBy`.

## Fixed along the way
A test caught that reading the expense provider with no listener would hang, because Riverpod can pause it. The balance check now keeps a listener during the read.

## Test plan
- [x] `flutter analyze` and `dart run custom_lint`: no issues
- [x] `flutter test`: all passing, including the real page and the leave dialog
- [x] `npm run build` and `npm test`: all passing, using a clock seam for the window
- [x] Gate: FND-09 and FND-10 are green

**Deploy note:** the updated callables must be deployed with the app. This PR deploys nothing.

Closes #57

🤖 Generated with [Claude Code](https://claude.com/claude-code)
