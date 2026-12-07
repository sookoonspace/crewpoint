# Pull request #166: feat(app): follow-up setup and saved templates

- **State:** merged
- **Opened:** 2026-11-12 by sookoonspace
- **Closed:** 2026-11-12
- **Merged:** 2026-11-12
- **Branch:** `feat/saved-templates-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/166

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

App half of #90 (Stage 1.9: Follow-up setup and save as template). Server half: #165.

- **Follow-up setup (Req 64):** after creating from a template without the fast path (Wedding, Cricket, Golf, Convention), the app opens `setup` (`SetupChecklistScreen`): dates, places and time zone, schedule (when the module is on), questions for attendees, and adding people (for those who read the roster). Each opens its screen and is ticked once done; **Skip for now** goes to the event. Event settings has **Finish setting up** to return later. Party and Blank still go straight back.
- **Save as template (Req 65):** Event settings has **Save as template**, a dialog named after the event; a failure keeps the name and can be tried again; an empty name is refused.
- **Picker:** **Your templates** come first (`myTemplatesProvider`), open `/dashboard/create/mine/:savedTemplateId`, which sends `savedTemplateId` to `createEvent`, and can be deleted after a confirmation.
- **Fixed in passing:** at 200% text on a phone, the "Draft created" note's action button was wider than the screen; at large text the note now goes without it (the event screen has Publish).

**GE-06** is now finished (each template creates with no code differences, #89; saved as a new template and created again, here and in #165) and on the CI list.

Tests: journeys for setup, skipping, saved templates (create and delete) and the checklist at 375 px and 200% text; settings tests for saving. `flutter analyze`, `custom_lint` clean; `flutter test` 1,559 pass.

Closes #90

🤖 Generated with [Claude Code](https://claude.com/claude-code)
