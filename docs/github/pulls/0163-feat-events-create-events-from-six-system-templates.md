# Pull request #163: feat(events): create events from six system templates

- **State:** merged
- **Opened:** 2026-11-12 by sookoonspace
- **Closed:** 2026-11-12
- **Merged:** 2026-11-12
- **Branch:** `feat/templates-server`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/163

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Server half of #89 (Stage 1.9: System templates and picker). Req 38a, 62, 63a, 66.

- **Templates as data:** `assets/templates/{blank,party,wedding,cricket_tournament,golf_outing,convention}.json` plus `index.json`, each versioned. Each sets modules, labels, renamed roles (`{name, base}` on a preset), fields, categories, the attendance policy and expense access. Event-specific words live only here (Req 2); neither folder is scanned by the naming guardrail.
- **Server copy:** functions deploy without the app's folder, so `npm run gen:templates` copies the files to `functions/templates/`; a test fails if the copy falls behind, like `role_presets.json`.
- **`validateTemplate`** checks modules, label concepts, fields, attendance policy, expense access, categories and roles (never the Owner).
- **`createEvent`** accepts a checked `templateId` (default `blank`, unknown refused) and, in one transaction, writes the event with the template's modules, labels and settings plus `templateVersion`, the field documents, the renamed role documents, and the owner's member document with the template's expense access. The event keeps its own copy, so a later template version never changes it. Events still start as `draft`.
- **Expense access defaults (Req 38a):** Everyone for Party, Wedding and Blank; Selected with nobody chosen for Convention; Only people involved for Cricket and Golf.

Template contents follow the acceptance fixtures (labels such as Guest party, Team and Match, Foursome and Round, Family; fields such as meal choice, playing role, cart and handicap, diet, kids activities and T-shirt size).

Tests: 11 template tests, 4 new `createEvent` tests, 6 acceptance tests (one per template). `npm run build` and `npm test` pass (1,140).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
