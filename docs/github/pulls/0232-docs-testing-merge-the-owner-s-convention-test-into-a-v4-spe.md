# Pull request #232: docs(testing): merge the owner's convention test into a v4 spec

- **State:** merged
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-21
- **Merged:** 2026-11-21
- **Branch:** `docs/convention-test-v4`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/232

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Summary
The owner rewrote the convention test with the plans made since v3. This PR merges it into `CREWPOINT_CONVENTION_TEST_v4.md`, so nothing is lost and no scenario ID changes meaning. No app code changes.

- **New areas, with new ID prefixes:**
  - The waterpark day, with shuttles and waivers (**W**).
  - The raffle (**RF**). The old R prefix is safety.
  - Budget lines and the sponsorship list (**BG**).
  - Paid helpers (**HL**). The old S prefix is scale.
  - 21+ wristbands (**AL**).
  - Notifications N-24 to N-32.
- **Kept and updated to the new rules:** $150 per adult and no quiet hours. This covers the payment edge cases C-09 to C-20, sponsorships D, roster import X, scale S, safety R, privacy Z, operations O, accessibility U and the event-day edge cases J-10 to J-16.
- **Retired:** N-10 (quiet hours by time zone), because the event has none. Its two tests still check personal quiet hours, now without a scenario ID.
- **Seed and checks:**
  - The new seed `derod_convention_2027_v4.json` adds F11 and the workbook's sponsorship list and pledges.
  - `spec_check_test.dart` recomputes every §4 number from it: headcounts, meals, fees, waterpark cost and shuttle seats, hotel, sponsorship, raffle, helpers and reminder dates. All 34 checks pass.
- **Updated tests:**
  - The finished counts test (B-04, B-05, B-10, B-14), agenda test (J-05, J-06) and schedule tests (A-02, A-05) now use the v4 seed and schedule, with Saturday lunch as a park session and a hotel session.
  - All 61 finished scenarios are green.
- **Records:**
  - `scenarios.json` follows v4 (206 scenarios).
  - `generate_report.py` reads v4, accepts two-letter prefixes and BLOCKED, and takes the priorities from §8. It wrote `CONVENTION_TEST_REPORT_v4.md`.
- **Platform plan:** every ID is assigned to one stage.
  - Stage 2: budget lines (moved forward from Stage 6), the sponsorship list and the raffle.
  - Stage 4: transport, the waterpark package and capacity alerts.
  - Stage 5: helpers and the 21+ flag.
  - Stage 6: helper pay reports.
  - `scripts/check_platform_plan.py` passes.

## Tests
- `flutter analyze`: no issues. The naming guardrail passes.
- The acceptance suites ran in full, the counts suite on the emulators. `check_finished.py` reports 61 of 61 finished scenarios green, and the report generator found no contradictions.

## Owner input still open
- The budget workbook for BG-03 (BLOCKED until it is added).
- The raffle prize count (21 lines or 39 pieces).
- Whether "under $1,000" in the ask rule means cost × 1.10.
- Whether Photography & video takes one sponsor only.
- Whether pledge reminders stop at the event.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
