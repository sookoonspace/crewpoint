# Pull request #346: feat(money): show fees on the form and prices on the event page

- **State:** merged
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-08
- **Merged:** 2026-12-08
- **Branch:** `feat/fee-on-form`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/346

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #326 (Spec #321 Req 12, 13; L27). PR 3 of the plan, the app side. #326 closes once this merges and, with your approval, reaches dev.

## What
- **Form, "Fee so far"** (`registration.form.fee`):
  - Shows on the People step as people are added: each person with their age band on the event's first day, any group price, what the cap saves, add-ons and the total.
  - Worked out on the device by `RegistrationFormSpec.feeSoFar`. When editing, the Dart `repriceGroup` keeps the server's stored lines, as the server does.
- **Review** (`registration.form.review.fee`) asks the new `MemberCalls.quoteFee` and shows the server's fee, which wins where it differs. If the call fails, the device's figure stays.
- **Event page:** a Price section (`events.page.price`) with a short summary in English or Gujarati, for example "Child (up to 17) free, $150 per Adult (18+); Early-bird until Mar 1: $125 per Adult (18+)". It never shows who has paid. The server-rendered first page shows the same summary in English (`priceSummaryEn`).
- **Amounts** go through `formatMoney`, with US formatting in every language, so Gujarati shows the same figures (Req 40).
- **Strings:** new English and Gujarati entries for the event page and the form (ARB). The Gujarati review sheet is regenerated: 996 items.
- **Acceptance C-01:** `functions/test_acceptance/money.test.ts` registers F3, F4, F5 and F11 and checks $600, $150, $450 and $150, with Neel (17 on the first day) a kid and Rohan (18) an adult. It's added to `finished_scenarios.json` and `scenarios.json`, and the v4 report is regenerated (51 pass).
- **Docs:** CLAUDE.md, both "What CrewPoint Can Do" copies, both to-do copies, the release checklist, the function registry, and the GitHub mirror.

Note: the branch's commit message says "Closes #326"; it will be squash-merged with a "Part of #326" message, so #326 stays open until the dev deploy.

## Checks
- `flutter analyze`: 0 issues. `dart run custom_lint`: none. `flutter test`: 2,108 passed.
- Design guard, ARB completeness, Gujarati spelling, naming guardrail and cspell pass.
- Server: the price summary and event page tests pass (16).
- Acceptance: Flutter and jest runs regenerated the report. The 7 jest failures are N-08, N-09, N-14, N-18, N-21 and S-03 (Stage 3 messaging) plus a Stage 3 quiet-hours test. None is finished, and the gate passes.
- New tests:
  - `test/journeys/registration_fee_journey_test.dart` (6): running total, Review using the server's fee, fallback, no prices, 320 px at 200% text in dark mode in English and Gujarati.
  - event page summary in English and Gujarati.
  - `test/app/features/money/reprice_test.dart` (4).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
