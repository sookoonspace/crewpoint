# Pull request #137: docs(legal): cover children and Canada in the privacy policy

- **State:** merged
- **Opened:** 2026-11-08 by sookoonspace
- **Closed:** 2026-11-08
- **Merged:** 2026-11-08
- **Branch:** `docs/privacy-policy-children-canada`
- **Labels:** documentation
- **Link:** https://github.com/sookoonspace/crewpoint/pull/137

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #74.

## What changes (privacy policy 1.1, still a draft until counsel approves)
- **Children:** accounts are 13+, or older where local law requires (14 in Quebec, up to 16 in parts of the EU, for counsel to confirm). Children have no accounts.
  - Their details are entered only by a linked parent or guardian, or an organizer whose role may manage attendees.
  - Birth dates and private details are shown only to permitted roles, and reports show age bands.
  - Parents can see, correct or delete a child's details. A parent's account deletion removes the children they entered, unless another linked adult remains.
  - This replaces the old line "we do not knowingly collect data from under-13s", which contradicted events that register young children.
- **Canada:** rights under PIPEDA and provincial laws, including Quebec's Law 25: access, correction, withdrawing consent, portability in Quebec, a 30-day reply, complaints to the Office of the Privacy Commissioner of Canada or a provincial commissioner, and storage in the United States.
- **UK:** the UK GDPR is named, with the ICO as the regulator.
- **Brought up to date with Stage 1:**
  - Attendee data that organizers enter, roles, and a new "Who can see what" section (payment handles only to people who share an event, the expense access setting, task budgets).
  - Account deletion now describes per-event anonymous IDs, the ownership succession and deleted profiles, replacing the old `deleted_user` wording.
- **Terms:** the age line now matches the policy.
- **For counsel:** four "Counsel to confirm…" notes list the open legal questions.
- `scripts/build_legal_html.dart` regenerated `assets/legal/` and `web/legal/`.
- **Backlog:** `ai_specs/todo.md` has the TODO: a lawyer must approve this policy before the #44 platform work moves to prod, including the migration in Req 34. Dev and stg carry on.

## Tests
New `test_acceptance/privacy_policy_test.dart` checks Z-01 and Z-04 against the policy text. It also checks the source, the bundled copy and the hosted page match. They pass. Z-01 and Z-04 also need the participant and deletion work in later items, so they stay off the finished list for now.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
