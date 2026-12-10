# Pull request #356: feat(money): ask the Owner the country of the event's Stripe account

- **State:** merged
- **Opened:** 2026-12-10 by sookoonspace
- **Closed:** 2026-12-10
- **Merged:** 2026-12-10
- **Branch:** `feat/stripe-account-country`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/356

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

After #355, Stripe refused new accounts on dev: `identity_country_required` (the country is needed before the merchant configuration, and can never change). Owner decision (Dec 10): the Owner picks it.

- Server: `startStripeOnboarding` takes `country` (`US`, `CA`, `GB`; `STRIPE_COUNTRIES`), required only when making a new account (`countryRequired`), sent as `identity.country`, kept as `country` on `moneyAccount/current`. Continuing setup needs none.
- App: Connect Stripe first opens `StripeCountrySheet` (United States, Canada, United Kingdom, starting from `countryForTimeZone(event.timeZone)`, "can't be changed later"), then Continue to Stripe. Keys `money.settings.stripe.country.{US|CA|GB|continue}`. Strings in English and Gujarati; Gujarati review sheet regenerated (1,172 items).
- Docs: CLAUDE.md, to-do list, What CrewPoint Can Do. Includes the GitHub mirror for #355.

The function and the web app must deploy together: the new server refuses a new account without a country, which only the new app sends.

## Tests

- Server: country required, invalid country refused, sent as `identity.country`, kept, not asked when continuing; gateway body includes `identity.country`.
- App journeys: the sheet starts from the time zone (Chicago → US, London → UK), choosing Canada connects with `CA`, closing it connects nothing, Continue setup asks nothing, refusals still say why.
- `flutter analyze` clean; `flutter test` 2,192 pass; functions `npm test` (see CI).

Refs #329

🤖 Generated with [Claude Code](https://claude.com/claude-code)
