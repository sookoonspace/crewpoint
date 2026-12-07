# Issue #95: Stage 1 exit: Stage 1 exit verification

- **State:** open
- **Opened:** 2026-11-03 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/95

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Confirm Stage 1's exit criteria: every scenario is proven, and all five event types can be set up with no code differences.

## Required context
- The stage finishes when its exit criteria pass, without cutting anything (L4, L5).
- H-06's fee and receipts wording arrives in Stage 2. Stage 1 proves combined roles, own-group access, and that no other money is visible, and the report says so.

## Acceptance criteria
- [x] Every scenario has a passing test, or a recorded manual result where a person is needed: A-01, A-02, A-05, B-04, B-05, B-10, B-14, H-01, H-02, H-05, H-06, H-07, J-05, J-06, L-01, L-02, O-01, O-02, O-03, S-01, S-02, S-07, S-08, X-01, X-02, X-03, X-05, X-06, Z-01, Z-04, GE-01, GE-02, GE-03, GE-04, GE-05, GE-06, GE-07, GE-08, GE-09, PA-01, PA-05, WE-07, WE-08, WE-10, GAP-CON-01, GAP-ANY-33, GAP-CRK-29, GAP-CON-30, GAP-ANY-31, GAP-WED-32, GAP-WED-12, GAP-WED-14, FND-01, FND-02, FND-03, FND-04, FND-05, FND-06, FND-07, FND-08, FND-09, FND-10, FND-11, FND-12.
- [ ] All scenarios above pass in the acceptance suite, and the guardrail runs in CI.
- [ ] A party, wedding, cricket, golf and convention event can each be set up from a template on a real phone, on web, and in the fixtures, with no code differences between them.
- [x] Every role is proven against every restricted path.
- [x] The 400-person fixture meets its baseline, and the 2,000-person tier is measured.
- [x] `docs/testing/CONVENTION_TEST_REPORT_v3.md` is updated as scenarios turn green, with VENDOR rows marked as platform requirements.
- [x] `CLAUDE.md` matches what was built.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` all pass.

## Covers
- Requirements: 79-81
- Testing Strategy: 6, 7
- Interview Ledger: L4, L5

## Blocked by
- #46 Stage 1.1: Glossary and naming guardrail
- #47 Stage 1.1: Backlog and gap triage
- #48 Stage 1.1: Backend tests in CI and general acceptance suite
- #49 Stage 1.2: Server-validated expenses
- #50 Stage 1.2: Server-written settlements and notices
- #51 Stage 1.2: createEvent callable and no added strangers
- #52 Stage 1.2: Urgent message limits and message size
- #53 Stage 1.2: Task permissions
- #54 Stage 1.2: memberLimit and safe joins
- #55 Stage 1.2: CSV formula neutralising
- #56 Stage 1.2: Complete deletion
- #57 Stage 1.2: Departed members and dispute window
- #58 Stage 1.2: Administration limits
- #59 Stage 1.3: Event configuration and settings screen
- #60 Stage 1.3: Status lifecycle
- #61 Stage 1.3: Label resolver
- #62 Stage 1.3: Modules and event hub
- #63 Stage 1.3: Event time zones
- #64 Stage 1.4: Minimum app version
- #65 Stage 1.4: Permissions, presets, member documents and migration script
- #66 Stage 1.4: Cutover to permissions
- #67 Stage 1.4: Role screens and invite carrying a role
- #68 Stage 1.4: Crews and task crew
- #69 Stage 1.4: Co-owners and ownership transfer
- #70 Stage 1.4: Vendor scope and role matrix
- #71 Stage 1.5: Move budgetEstimate and payment handles
- #72 Stage 1.5: Expense access setting
- #73 Stage 1.5: No money leaks elsewhere
- #74 Stage 1.5: Privacy policy update
- #75 Stage 1.6: Participants, groups and roster
- #76 Stage 1.6: Custom fields and categories
- #77 Stage 1.6: Roster import
- #78 Stage 1.6: Account linking and deletion of participant data
- #79 Stage 1.6: Invite link, QR and /join/:code
- #80 Stage 1.6: Member picker and screens at scale
- #81 Stage 1.7: Sessions and venues
- #82 Stage 1.7: Attendance policies and personal agenda
- #83 Stage 1.7: Server-calculated counts
- #84 Stage 1.7: Count export and freeze
- #85 Stage 1.8: Chat paging and mirror fixes
- #86 Stage 1.8: Chat summary for the inbox
- #87 Stage 1.8: Expense and task mirrors apply only changes
- #88 Stage 1.8: Load fixture, baselines, costs and large pushes
- #89 Stage 1.9: System templates and picker
- #90 Stage 1.9: Follow-up setup and save as template
- #91 Stage 1.10: Restore rehearsal
- #92 Stage 1.10: Crash reporting
- #93 Stage 1.10: Backend alerts and outside billing check
- #94 Stage 1.10: Live sign-in check
