# Pull request #261: feat(registration): add the event's registration settings

- **State:** merged
- **Opened:** 2026-11-24 by sookoonspace
- **Closed:** 2026-11-24
- **Merged:** 2026-11-24
- **Branch:** `feat/registration-settings`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/261

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #239 (Spec #233 Req 3, 6, 8, 11, 16-19, 60, 67).

## What changes
- **Event settings → Registration** (`settings/registration`, `event.manage`). It sets:
  - who can register (anyone with the link, or invited groups only)
  - capacity, the deadline (in the event's time zone) and review on or off
  - extra guests per group and the hours to accept an offered place (72 by default)
  - the role for people who register
  - the form's built-in parts: People (or age only), Stay, Session choices, Waivers and Contact
  - sections and their order, and who sees each question
  - the after-registration note and a replacement from a date

  Questions are still edited on the Fields screen.
- **Conditions are one level deep.** A question is shown to a category, or when one yes/no or choice answer has a value. Nothing can depend on a question that has a condition. The screen doesn't offer such choices, and the server refuses them.
- **Link name.** `claimEventSlug` keeps names unique across CrewPoint in `eventSlugs/{slug}`. Names are lower-case, and a taken one gets "Another event already uses this link." Changing the name releases the old one, and deleting the event releases it too.
- **Role safety.** The role for people who register must hold only self-service permissions and is never Owner, because anyone can register on an open event.
- **Templates** (now version 2):
  - Convention, Cricket tournament and Golf outing are open; Wedding, Party and Blank are invited.
  - Cricket and Golf register people as a `player` role, named Player and Golfer.
  - `labels.registration` gives RSVP, Team entry or Entry.
  - Saved templates keep these settings, without dates or the link name.
- **Rules.** Clients can't change `settings.registration`, and `eventSlugs` has no client access. Both are in the role matrix.
- **Strings.** New strings are in English and Gujarati. The Gujarati is my draft, so `docs/i18n/gujarati-review.pdf` is regenerated for review.

## Decisions to check
- Dates in `settings.registration` are stored as milliseconds, not Timestamps, because the app mirrors settings on the device as JSON.
- The after-registration note is plain text for now. Text and Gujarati are stored as `{en, gu}`, so #254 can add the Gujarati.
- Blank's "invited, with personal links" is the `invited` mode, since every invited group gets a personal link.

## Verification
- Functions: `npm run build` passes, and `npm test` passes all 1,491 tests.
- Backend acceptance: only the 7 known Stage 3 reds, as on `main`.
- Flutter: `flutter analyze` and `dart run custom_lint` are clean. `flutter test` passes, including the new journeys at 320 px with 200% text in dark mode and in Gujarati.
- Flutter acceptance: only the planned reds A-03, J-09, K-03, U-01 and U-03.
- cspell and the naming guardrail are clean.

## Deploy
Deploy firestore rules and functions together, then the web app. There are no index changes.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
