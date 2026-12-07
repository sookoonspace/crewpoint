# Issue #46: Stage 1.1: Glossary and naming guardrail

- **State:** closed
- **Opened:** 2026-11-03 by sookoonspace
- **Closed:** 2026-11-03
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/46

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #44

## What to build
Add `GLOSSARY.md` with the agreed general vocabulary, and a CI test that fails when event-specific words appear in code or user-facing strings.

## Required context
- `ai_specs/event-platform-plan.md` for the convention, cricket, golf, wedding and party examples.
- `.github/workflows/flutter.yml` for where the guardrail runs.

## Acceptance criteria
- [x] `GLOSSARY.md` has a one-line definition of each of: Event, Organizer, Member, Participant, Group, Category, Session, Crew, Registration, Custom field, Pass, Charge, Payment, Contribution, Goal, Update, Incident, Audience.
- [x] `GLOSSARY.md` includes the convention, cricket, golf, wedding and party examples from the plan.
- [x] CI fails if the words `family`, `meal`, `derod`, `wedding`, `cricket`, `golf` or `tee` appear as whole words in identifiers or user-facing strings in `lib/` or `functions/src/`, outside the template data in Req 62.
- [x] The guardrail ignores comments, Riverpod's `.family`, and `fontFamily`. Any other exception is listed explicitly.
- [x] The architecture, RBAC and data-model sections of `CLAUDE.md` have a note that they are updated as each slice lands.
- [x] Tests for scenario GE-05 are passing in the acceptance suite, and finished IDs are added to the CI list from Req 5a. A scenario shared with another Work Item is finished when all of its parts are.
- [x] `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass, as relevant to the change, using emulators and seams only.

## Covers
- Requirements: 1-2
- Scenarios: GE-05
- Interview Ledger: L1, L2

## Blocked by
None - ready to start
