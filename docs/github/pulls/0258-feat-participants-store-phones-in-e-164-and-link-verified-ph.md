# Pull request #258: feat(participants): store phones in E.164 and link verified phones

- **State:** merged
- **Opened:** 2026-11-22 by sookoonspace
- **Closed:** 2026-11-22
- **Merged:** 2026-11-22
- **Branch:** `feat/phone-linking`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/258

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #237 (Spec #233 Req 13, 17; Technical Decision 5; L24).

## What changed
**Phone numbers in E.164**
- `normalisePhone` and `countryForTimeZone` in `functions/src/participants/phone.ts` and `lib/app/features/participants/domain/models/phone.dart`. Both run `functions/test/fixtures/phone_cases.json` (29 numbers, 11 time zones), as `attends()` does.
- A number typed without a prefix is read in the event's country, taken from its time zone: UK zones mean the UK, Canadian zones Canada, anything else the US. Events don't have a country field, and sign-in codes only go to those three countries.
- Used by the group screen's cards (`PersonCard`, adults), the person form (a new Phone field in the private section, adults) and imports (a `phone` column, guessed from Phone / Mobile / Cell, with a `badPhone` row problem).
- `firestore.rules` accepts `phone` in private details only in E.164 form.

**Linking**
- `linkMyParticipants` matches the token's `phone_number` as it matches a verified email, through the new pure `decideLinks`. An email match and a phone match on two different adults count as two adults, so an organizer decides. An unverified email alongside a verified phone links by the phone only.
- `participantKeys` keeps a `phoneKey` (HMAC), so a deleted account's number links back and gets its number restored.
- Shared cases in `functions/test/fixtures/linking_cases.json`: phone, household, mixed, match key, badly entered numbers.
- Link requests carry `phone`. The organizer's screen shows the email, the phone or both.
- Two new collection-group index overrides: `private.phone` and `participantKeys.phoneKey`.

**App**
- `AuthUser` and `AppUser` carry `phoneNumber`.
- `AccountLinker` asks to link when the email is verified or the account has a phone number.

## Notes
- A re-import refills an unnamed entry by its import ID, as before. Phone and email aren't used for that, because a household often shares one.
- Phone sign-in itself (sending and confirming the code) is #238. This PR makes linking ready for it.
- Deploying this needs the new indexes deployed along with functions and rules.

## Verification
- `cd functions && npm run build`: clean. `npm test`: 1,408 passed (76 suites) on `demo-crewpoint`.
- No new callables. No new restricted paths (`phone` is a field in an existing path, covered by a new rules test).
- `flutter analyze`: no issues. `dart run custom_lint`: no issues. `flutter test`: 1,738 passed, 5 skipped.
- cspell clean; naming guardrail passes.
- Acceptance suites: no finished scenario red. The reds are the same planned gaps as on `main`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
