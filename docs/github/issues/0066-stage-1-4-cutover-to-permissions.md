# Issue #66: Stage 1.4: Cutover to permissions

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-17
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/66

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Move every rule, callable, trigger and UI gate to permissions, switch "my events" to member documents, and roll out on dev and stg in the Spec's order.

## Required context
- Approved with the Work Item proposal (2026-11-03): permissions that do not exist until #66 are treated as owner or admin until that cutover, then #66 moves the check to the named permission.
- Approved with the Work Item proposal (2026-11-03): migration maps creator to Owner, admins to Admin, and everyone else to Participant. Adding your own expense and creating tasks stay open to every member except Observer and Vendor, because no catalogue permission covers them and Req 34 preserves access.
- The arrays appear across app and functions code: `grep -rlE 'memberIds|adminIds' lib functions/src`.
- `lib/app/core/providers.dart`, `firestore.rules`, `functions/src/index.ts`, and `Event.isOwner` / `isAdmin` / `isMember`.
- `crewpoint-dev` holds the owner's real data. Billing is the first thing to check if callables or deploys fail.
- This is the Spec's biggest unknown. Follow-Ups says to review pace after slice 1.4.

## Acceptance criteria
- [x] "My events" uses a collection-group query on member documents, then reads the event documents.
- [x] Every Firestore path, callable and trigger uses permissions instead of `creatorId`, `adminIds` or job titles.
- [x] UI gating reads the same permissions and updates live if a role changes while a screen is open.
- [x] Rules check one permission with one member-document read.
- [x] Holding several roles grants the union, and own-group access applies regardless of role.
- [x] Adding your own expense and creating tasks work for every member except Observer and Vendor.
- [x] The interim owner-or-admin checks from #52, #53, #57, #58, #59, #60 and #62 now read the named permissions.
- [x] Membership and ownership use server transactions, and other documents use last-write-wins with server timestamps.
- [x] If access is lost while on a screen, the app shows a clear message and returns to the event list.
- [x] Permission-denied responses are shown as understandable messages, and logged, never as raw errors.
- [x] (Dev done and recorded 2026-11-17; stg deferred by the owner, in `ai_specs/todo.md`.) On dev, then stg, the order is: confirm a fresh backup; run the dry run, then the migration, keeping the old arrays; deploy functions and rules together; release the app and raise the minimum version; run the verification script. The result is recorded.
- [x] The rollback before array removal is documented and tested: redeploy the previous rules and functions and lower the minimum version.
- [x] Removing the old arrays is a separate later step, and is added to `ai_specs/todo.md`, with prod.
- [x] Prod is not touched: it waits for the lawyer approval in Req 39.
- [x] `CLAUDE.md` RBAC and data-model sections are updated, and `docs/cloud-functions-guide.md` lists changes.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenario H-06 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 13
- Requirements: 25, 28-29, 34 (rollout), 76-77
- Technical Decisions: 2, 3
- Scenarios: H-06
- Interview Ledger: L9, L16

## Blocked by
- #49 Stage 1.2: Server-validated expenses
- #50 Stage 1.2: Server-written settlements and notices
- #51 Stage 1.2: createEvent callable and no added strangers
- #52 Stage 1.2: Urgent message limits and message size
- #53 Stage 1.2: Task permissions
- #54 Stage 1.2: memberLimit and safe joins
- #56 Stage 1.2: Complete deletion
- #57 Stage 1.2: Departed members and dispute window
- #58 Stage 1.2: Administration limits
- #60 Stage 1.3: Status lifecycle
- #62 Stage 1.3: Modules and event hub
- #64 Stage 1.4: Minimum app version
- #65 Stage 1.4: Permissions, presets, member documents and migration script

## Comments

### sookoonspace on 2026-11-06

Note from implementation (2026-11-06):

- **H-06 finishes with #72.** This item proves combined roles (the union) and own-group access through `editsOwnGroup`. "Sees no other money" needs expense reads limited to `involvedUids`, which is #72. The H-06 money test is in the acceptance suite as a planned gap, and H-06 joins the finished list when #72 lands.
- **Permissions chosen for checks the catalogue does not name.** Deleting an event uses `event.transfer`, which only the Owner holds. Editing or deleting someone else's expense, and recording a payment for someone who has left, use `money.record`. Removing someone who holds `members.manage`, and promoting or demoting, use `roles.manage`. Event-level notices of a new member go to `members.manage` holders.
- **No "last admin" guard.** The creator is always Owner and cannot be demoted, so an event can never lose everyone who manages it.

### sookoonspace on 2026-11-06

Reopened: merging #117 closed this automatically, but #66 is not done. The code is merged (#117 rules and functions, #118 app, #119 runbook and rollback test). Still open: running the rollout on dev, then stg, following docs/ops/permissions-cutover.md, and recording the result. That waits for a confirmed backup and the owner's go-ahead. H-06 finishes with #72.

### sookoonspace on 2026-11-06

Owner decision (2026-11-06): no staging rollout during Stage 1. The full test happens on dev once all Stage 1 work is done, so the staging step is deferred, not blocking. #66 stays open for the minimum-version step and H-06 (finishes with #72). Work on #67 starts now.
