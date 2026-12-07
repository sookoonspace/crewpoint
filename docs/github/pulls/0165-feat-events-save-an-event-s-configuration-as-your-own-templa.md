# Pull request #165: feat(events): save an event's configuration as your own template

- **State:** merged
- **Opened:** 2026-11-12 by sookoonspace
- **Closed:** 2026-11-12
- **Merged:** 2026-11-12
- **Branch:** `feat/saved-templates-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/165

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Server half of #90 (Stage 1.9: Follow-up setup and save as template), Req 65.

- **`saveAsTemplate`** (callable, `event.manage`): keeps an event's configuration in `users/{uid}/templates/{id}`. It copies modules, labels, attendance policy, categories, expense access by role (named people are dropped), fields, and changed or custom roles (with their permissions), plus the system template it began from. **Never** people, money, messages, tasks, sessions, dates, venues or the title. Up to 50 per person; name 1 to 60 characters.
- **`createEvent`** accepts `savedTemplateId`, read inside the transaction from the caller's own templates only (anyone else's is refused), validated like a system template. The new event records `savedTemplateId` and keeps the base `templateId`, so things such as invite expiry defaults still work.
- Template roles may now carry their own `permissions` instead of a preset `base`; `validateTemplate` checks them against the catalogue.
- **Rules:** `users/{uid}/templates` is read and deleted by its owner only, and written by nobody from the app.
- **Account deletion** removes saved templates with the rest of the person's data.

Tests: `templateFromEvent`, `saveAsTemplate` (including that no people, money or messages are copied, and a new event from it has none), rules, deletion, and the GE-06 acceptance test (save and create again). `npm run build` and `npm test` pass (1,147).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
