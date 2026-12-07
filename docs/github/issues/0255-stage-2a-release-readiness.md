# Issue #255: Stage 2A: Release readiness

- **State:** open
- **Opened:** 2026-11-21 by sookoonspace
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/255

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
Close out 2A: the release checklist with the owner's Gujarati sign-off and the manual checks, the acceptance suite brought up to date, and the Spec's follow-ups.

## Required context
- Spec #233 Req 59b, 69 (record); Testing Strategy 6, 7; Follow-Ups.
- `test_acceptance/fixtures/scenarios.json`, `finished_scenarios.json`, `check_finished.py`, `generate_report.py`, `docs/testing/CONVENTION_TEST_REPORT_v4.md`, `scripts/check_platform_plan.py`.
- L32 (glossary terms) was delivered by PR #234.

## Acceptance criteria
- [ ] `docs/release/registration-release-checklist.md` exists and is complete: "Gujarati reviewed by a native speaker" signed off by the owner from a generated sheet of every Gujarati string added or changed since the last release beside its English (each OK or corrected; corrections join the spelling list); cspell green; the manual checks of Testing Strategy 7 (Req 59b).
- [ ] Manual checks recorded: real email delivery to Gmail, Outlook and Yahoo from the sending domain (O-04); a real SMS code to US, Canadian and UK numbers; email links on iPhone and Android with and without the app and on a second device; the speed budget under Req 69's conditions in `docs/testing/load-baselines.md`; Savita's unaided web registration in Gujarati (U-05).
- [ ] Scenarios L-03 to L-07, B-01 to B-03, B-06 to B-09, B-11 to B-13, B-15, B-16, W-01, W-05, Z-02, Z-03, N-01, N-02, N-22, PA-02, WE-01 to WE-05, GAP-WED-13, GAP-ANY-02 and GAP-ANY-03 have tests named by ID; `scenarios.json` is updated, finished ones are in `finished_scenarios.json`, and the v4 report is regenerated.
- [ ] L-04 in `docs/testing/CREWPOINT_CONVENTION_TEST_v4.md` reads "email sign-in link"; `ai_specs/event-platform-plan.md` shows Stage 2 split into 2A, 2B, 2C and the raffle, with basic email and registration-path Gujarati in 2A; `scripts/check_platform_plan.py` passes.
- [ ] CLAUDE.md's Architecture sections cover registrations, public routes, email and languages.
- [ ] Acceptance suite and both CI suites green.
- [ ] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- Requirements: 59b, 69
- Testing Strategy: 6, 7
- Interview Ledger: L2, L3, L14, L28, L31, L32

## Blocked by
- #235
- #236
- #237
- #238
- #239
- #240
- #241
- #242
- #243
- #244
- #245
- #246
- #247
- #248
- #249
- #250
- #251
- #252
- #253
- #254
