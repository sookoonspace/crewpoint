# Pull request #107: fix(account): make account and event deletion complete

- **State:** merged
- **Opened:** 2026-11-04 by sookoonspace
- **Closed:** 2026-11-04
- **Merged:** 2026-11-04
- **Branch:** `fix/complete-deletion`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/107

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Implements #56, part of Stage 1 (#44). Finishes FND-08, and the shared-record half of Z-04.

- **Account deletion:** removes `chatReads`, `eventMutes` and every `private` document. In shared records, the user ID becomes one anonymous ID per person per event, across expense payers and splits, `involvedUids`, `createdBy`, `completedBy`, and chat senders and notices.
- **Ledgers:** still balance, with the same debts. Two deleted people are never merged, which the old shared `deleted_user` did.
- **Event deletion:** removes every subcollection, including checklists and anything added later, plus members' personal documents for that event only.

## Decisions worth a look
- **Anonymous IDs come from a per-event secret** in `events/{id}/anonymisation/secret`, readable only by the server. A person cannot be traced back from the ID, and a retry after a partial failure gets the same ID instead of splitting them in two.
- **Membership now changes last:** it used to commit first, so a retry could not find the event and left the real ID behind. A test forces a failure part-way to prove this.
- **Expenses are read per event:** older records have no `involvedUids`, and Firestore cannot query inside splits.

## Still to do
Z-04 stays off the finished list until the privacy policy (#74) and participant data (#78) land.

## Test plan
- [x] `flutter analyze`: no issues
- [x] `flutter test`: all passing
- [x] `npm run build` and `npm test`: all passing, including completeness and ledger balance tests
- [x] Gate: FND-08 is green. Both Z-04 tests now pass

**Deploy note:** the updated callables must be deployed. This PR deploys nothing.

Closes #56

🤖 Generated with [Claude Code](https://claude.com/claude-code)
