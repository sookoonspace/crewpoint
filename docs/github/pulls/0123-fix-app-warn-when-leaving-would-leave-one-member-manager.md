# Pull request #123: fix(app): warn when leaving would leave one member manager

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `fix/leave-warning-two-managers`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/123

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #67. Settles the open question from #122. The owner chose the "at least 2" reading from H-07.

## What
- **The leave warning** now shows when leaving would leave at most one person who can invite and remove people, and names them:
  > After you leave, only Olivia can invite and remove people. Give someone else that permission first, so there is always a backup.
- **If the person leaving is the only one**, they get the existing "only one" warning.
- **It never blocks leaving.** If the name can't be read within 2 seconds, it says "one other person".
- **Req 31** is reworded in the Spec (#44, a comment there explains why) and in #67, and both local copies match.

## Tests
- `leave_event_warning_test.dart`:
  - Admin with only the Owner left: warned, Olivia named, can still leave.
  - The only holder: warned.
  - Two others left: no warning.
  - Someone without the permission: no warning.
- `flutter analyze` is clean and `flutter test` passes 1,123.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
