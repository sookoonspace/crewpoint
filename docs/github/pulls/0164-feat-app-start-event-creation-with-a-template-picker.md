# Pull request #164: feat(app): start event creation with a template picker

- **State:** merged
- **Opened:** 2026-11-12 by sookoonspace
- **Closed:** 2026-11-12
- **Merged:** 2026-11-12
- **Branch:** `feat/templates-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/164

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

App half of #89 (Stage 1.9: System templates and picker). Server half: #163.

- **`/dashboard/create`** is now the template picker (`TemplatePickerScreen`): the six templates from `assets/templates/` (via `templateCatalogueProvider`), each with its name, description and icon; Party and Blank are marked "Just a title and a date". Loading, and a load failure with Try again.
- **`/dashboard/create/:templateId`** is the form, now sending `templateId` to `createEvent` and titled "New party event" and so on. After creating, it returns straight to the event list (no further screens, Req 63), with "Publish and invite" offered as before.
- The form's hard-coded words (title, description, start date, currency, errors, Create event) now go through `context.strings`, and the date field has a key.
- Template icons use neutral names (`add`, `celebration`, `heart`, `bat`, `flag`, `groups`) in the data and in `AppIcons`, so no event-specific word appears in app code (Req 2).
- Tests: `systemTemplatesOverride()` feeds the templates from the files, and `fakeCreateEventCall` applies them as the server does. The create robot uses bounded pumps.

**PA-01** (acceptance, 375 px): picker → Party → title → date → create, five steps, then back on the event list with the party as a draft. Finished and on the CI list. **GE-06** also needs save-as-template (#90), so it is not finished yet.

Tests: template model 5, picker 3 (including 200% text), journeys for every template, PA-01. `flutter analyze`, `custom_lint` clean; `flutter test` passes.

Closes #89

🤖 Generated with [Claude Code](https://claude.com/claude-code)
