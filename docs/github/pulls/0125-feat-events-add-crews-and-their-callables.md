# Pull request #125: feat(events): add crews and their callables

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `feat/crews-backend`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/125

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #68 (Stage 1.4 crews), part 1 of 2: the backend. The Crews screen and task crews follow in part 2.

## What
- **`events/{id}/crews/{crewId}`**: a crew, holding its name. Members read crews, and only the server writes them.
- **`saveCrew`:** creates a crew, or renames one.
- **`setCrewMembers`:** sets exactly who is in a crew.
  - Adds or removes the crew from `crewIds` on member documents, keeping other crews, roles and permissions.
  - Everyone must be a member.
  - On an event with no member documents yet, it writes them from the arrays.
- **`deleteCrew`:** deletes the crew, takes it off everyone in it, then clears `crewId` from its tasks in chunks. The tasks stay. It is safe to retry.
- **All three need `members.manage`**, so an Admin can manage crews and a Crew lead can't. Archived events are refused.
- **Task rules:** a task's optional `crewId` must name a crew that exists. An unchanged crew is allowed, so a task can still be edited while `deleteCrew` is clearing it.
- **Docs:** registry and CLAUDE.md updated.

## Tests
- `crews.test.ts` (12) and new rules tests (3).
- `npm test`: 603 passed.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
