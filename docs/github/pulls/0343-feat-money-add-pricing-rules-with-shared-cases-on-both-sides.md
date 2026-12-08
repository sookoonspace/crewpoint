# Pull request #343: feat(money): add pricing rules with shared cases on both sides

- **State:** merged
- **Opened:** 2026-12-08 by sookoonspace
- **Closed:** 2026-12-08
- **Merged:** 2026-12-08
- **Branch:** `feat/pricing-rules`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/343

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #326 (Spec #321 Req 7, 7a, 9, 10; Technical Decision 2; Testing Strategy 1). This is the first of three PRs, as you chose: 1) pricing rules, 2) fees on every server path plus what the form and event page receive, 3) the form's "Fee so far", Review and the event page's price summary.

## What
- `priceGroup` exists twice, `functions/src/money/pricing.ts` and `lib/app/features/money/domain/pricing.dart`, and both run `functions/test/fixtures/pricing_cases.json` (19 cases).
- The order of Req 7a:
  1. Each person's price for their category, from the tier in force on their pricing date. The tier's last instant counts, and with several tiers the earliest still open applies; a tier without that category's price keeps the usual one.
  2. Someone with no category pays the default price (or $0) and is flagged `uncategorised`.
  3. The flat group price is added, but not to a group with nobody left.
  4. The cap applies to the people and group price together.
  5. Session add-ons are added on top of the cap.
  6. Finance's adjustments are added.
  7. The fee is never below $0, and "No fee" keeps the lines but owes nothing.
- The cases also cover age bands worked out on the event's first day (with the existing age functions on each side), removing a person (the cap applies again) and adding a person later at that day's prices.
- CLAUDE.md records the rules and your decision that groups added by hand or imported into a priced event get a quiet registration marked as added by the organizer.
- Also catches up the repo's copy of GitHub (#325, #326, PR #342) and marks the money settings as on dev in the to-do list.

## Checks
- `functions/test/money/pricing.test.ts` and `test/app/features/money/pricing_test.dart`: 19/19 each.
- `flutter analyze`: 0 issues. `npm run build`: clean.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
