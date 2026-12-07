# Issue #70: Stage 1.4: Vendor scope and role matrix

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-08
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/70

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Limit Vendors to their own tasks and payments, and prove every role against every restricted path on the server and in the UI.

## Required context
- Approved with the Work Item proposal (2026-11-03): migration maps creator to Owner, admins to Admin, and everyone else to Participant. Adding your own expense and creating tasks stay open to every member except Observer and Vendor, because no catalogue permission covers them and Req 34 preserves access.
- Open Question 5: a Vendor's view does not cover crew chat unless it is added to their role.
- Decided 2026-11-07: reading chat needs `chat.send`, so Vendors and Observers have no chat unless the Owner adds it to their role. Observers see only the event and its schedule: tasks assigned to them, and expenses they paid or share in, which is normally nothing. Organizers open expenses to them through #72.
- #71, #72 and later items add restricted paths, and extend this matrix as they land.

## Acceptance criteria
- [x] Vendors see only tasks assigned to them, and their own payments or documents.
- [x] A sponsor, vendor or observer sees only what their role allows.
- [x] A role matrix test proves every role against every restricted path, on the server and in the UI, using the Req 26a table.
- [x] Committee-style roles cannot read any money field through the API. The money fields arrive in #71 (`budgetEstimate`, payment handles) and #72 (expense access), which add these rows to this matrix; until then every contributing member reads expenses, as today.
- [x] The matrix shows Observer and Vendor cannot create tasks or expenses, and other roles can.
- [x] Domain logic, rules, callables and migrations in this item are written test first, one behaviour at a time.
- [x] Tests for scenarios H-05, WE-08 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- User Stories: 12
- Requirements: 32, 35, 82
- Testing Strategy: 2 (Rules and backend)
- Scenarios: H-05, WE-08

## Blocked by
- #67 Stage 1.4: Role screens and invite carrying a role
