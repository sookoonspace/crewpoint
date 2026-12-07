# Pull request #117: feat(rules): read permissions from member documents

- **State:** merged
- **Opened:** 2026-11-06 by sookoonspace
- **Closed:** 2026-11-06
- **Merged:** 2026-11-06
- **Branch:** `feat/permissions-cutover`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/117

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #66 (Stage 1.4 cutover), part 1 of 3: the backend. Part 2 moves the app, and part 3 has the rollout runbook and docs, and closes #66.

Nothing is deployed. The rollout waits for a confirmed backup and approval.

## Rules
- **Membership:** a member is someone with a member document, not someone in `memberIds`. Each privileged path checks one named permission with one member-document read (Req 27).

| Was | Now |
|---|---|
| Event settings, draft visibility, tasks after an event ends | `event.manage` |
| Deleting an event | `event.transfer` (Owner only) |
| Sending urgent / sending at all | `chat.urgent` / `chat.send` |
| Editing or deleting others' tasks and checklists | `tasks.manage`, or the task's creator |
| Deleting others' expenses | `money.record`, or the payer |
| Creating tasks | any member except those holding only Observer or Vendor |

- **"My events":** `/{path=**}/members/{id}` lets people read their own member documents in any event. A new `members.uid` collection-group index serves that query.
- **Old builds:** `allow list` on `memberIds` stays for app builds older than the cutover, until the arrays go. Drafts stay safe, because plain members still can't be in one.

## Functions
- **Callables:**
  - `changeEventCurrency` needs `event.manage`, and `generateInviteCode` needs `members.manage`.
  - `removeEventMember` needs `members.manage`, plus `roles.manage` to remove someone else who holds `members.manage`. The Owner can't be removed.
  - `promoteToAdmin` and `demoteAdmin` need `roles.manage`, so a Co-owner can promote and demote too.
  - `deleteEvent` needs `event.transfer`.
  - `markTaskComplete` accepts `tasks.manage`, the task's creator or its assignee. After an event ends, `event.manage` is also needed.
  - `saveExpense`: editing someone else's expense needs `money.record`, and Observers and Vendors can't add their own.
  - `recordSettlement` needs `money.record` to record a payment for someone who has left.
- **Triggers:** urgent pushes need `chat.urgent`. "Member joined" notices go to everyone holding `members.manage`.
- **Account deletion:** the next owner is whoever remaining holds `event.manage`, or else the first remaining member.
- **Unmigrated events:** functions fall back to the old arrays for an event with no member documents, so they behave the same before and after the migration.

## Behaviour change
`demoteAdmin` no longer refuses to demote "the last admin". The creator is always Owner and can't be demoted, so an event never loses everyone who manages it. The old test seeded an event whose creator wasn't in `adminIds`, and now proves exactly that.

## Tests
- **New tests, written before the changes:**
  - 8 rules tests read permissions from member documents.
  - 11 function tests each use a role that isn't Owner or Admin.
  - The H-06 acceptance tests.
- **Older rules tests:** 133 still pass unchanged. `getTestEnv` writes member documents for events seeded with arrays, using the migration mapping.
- **H-06:**
  - Passing: combined roles and own-group access.
  - Planned gap: "sees no other money" fails until #72 limits expense reads.
  - H-06 stays off the finished list, as noted on #66.
- **Suites:** `npm test` 567 passed, and `npm run build` is clean. The backend acceptance suite has 13 failures, which are the 12 planned gaps from before plus the H-06 money test.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
