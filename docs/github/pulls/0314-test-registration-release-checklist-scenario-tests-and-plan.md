# Pull request #314: test(registration): release checklist, scenario tests and plan split

- **State:** merged
- **Opened:** 2026-12-06 by sookoonspace
- **Closed:** 2026-12-07
- **Merged:** 2026-12-07
- **Branch:** `feat/registration-release-readiness`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/314

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #255 (release readiness). The checklist needs the owner's Gujarati review and the hand checks before #255 can close.

## What's in it
- **Release checklist** `docs/release/registration-release-checklist.md`: Gujarati sign-off, spelling checks, every manual check with what is done and what is left.
- **Gujarati review sheet** `docs/i18n/gujarati-review.pdf`, now 870 items: adds the event words (defaults and each template's) and the RSVP email buttons, with notes on every placeholder.
- **Scenario tests by ID**: L-03 (phone code), L-04 (email sign-in link), L-06 (Google then an email link is one account, on the Auth emulator), L-07 (registered on the web, same family in the app), B-06 (committee reads the log by name), B-13 (committee changes after the deadline), N-22 (email-only families get every registration email; partial, the rest is Stage 3), WE-04 (invited to some sessions only). 89 finished scenarios green; report regenerated.
- **Plan split**: Stage 2 is now 2A, 2B, 2C and the raffle; basic email and registration-path Gujarati moved from Stage 3 into 2A; B-08 (directory opt-in, out of 2A by the owner's decision) moved to Stage 5 with the directory. `check_platform_plan.py` reads the new headings and passes.
- L-04 now reads "email sign-in link".
- **Speed re-measured**: content 0.29 s (budget 4 s); app ready 8.6 s, down from 13.4 s but still over the 6 s budget. Recorded for the owner to decide.
- **Fix**: a group's change log showed a committee member's account ID instead of their name; it now names everyone who changed the registration.

## Checked locally
flutter analyze and custom_lint clean; flutter test 2053 passed; functions build; npm test 108 suites, 1865 tests; both acceptance suites with check_finished green; cspell clean.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
