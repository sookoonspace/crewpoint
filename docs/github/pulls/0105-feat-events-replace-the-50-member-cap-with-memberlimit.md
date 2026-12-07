# Pull request #105: feat(events): replace the 50-member cap with memberLimit

- **State:** merged
- **Opened:** 2026-11-04 by sookoonspace
- **Closed:** 2026-11-04
- **Merged:** 2026-11-04
- **Branch:** `feat/member-limit-safe-joins`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/105

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
Implements #54, part of Stage 1 (#44). Finishes FND-06, and the first half of S-01.

- **`memberLimit`:** caps how many people can log in. It is optional and off by default, and no value means unlimited. The fixed 50-member limit is gone.
- **Safe joins:** the check and write share one transaction. A test runs 8 joins at one place remaining and admits exactly 1.
- **`memberCount`:** kept on the event by `createEvent`, `joinEvent`, `removeEventMember` and `deleteUserAccount`.
- **Existing events:** `functions/scripts/backfillMemberCount.ts` sets a correct count. It is idempotent, and a dry run unless `--write` is passed.

## Still to do
- **Run the backfill:** it has not been run on any real project. It is a manual step for each project's deploy. Until then, an existing event's count is corrected the next time someone joins.
- **S-01 stays unfinished:** its invite expiry half is delivered by #79.

## Test plan
- [x] `flutter analyze` and `dart run custom_lint`: no issues
- [x] `flutter test`: all passing
- [x] `npm run build` and `npm test`: all passing, on the emulators
- [x] Gate: FND-01 to FND-06, GE-05, H-07 and N-00 are green

**Deploy note:** the updated callables must be deployed. This PR deploys nothing.

Closes #54

🤖 Generated with [Claude Code](https://claude.com/claude-code)
