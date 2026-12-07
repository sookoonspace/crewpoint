# Pull request #302: feat(registration): link to my registration once confirmed

- **State:** merged
- **Opened:** 2026-12-02 by sookoonspace
- **Closed:** 2026-12-02
- **Merged:** 2026-12-02
- **Branch:** `feat/registration-entry-points`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/302

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #233 (Req 9). Found on dev: a confirmed group's contact had no link back to My registration in the app.

- **Event screen:** a My registration entry when the member document's `registrationGrant` shows their registration made them a member (contact or linked adult), and the event has a link name. Not shown for groups added by hand.
- **Public event page:** signed in with a registration that isn't cancelled, See my registration replaces Register. It reads a separate status-only provider, refreshed with my registration after submitting, saving, answering an offer, accepting waivers or accepting an invite.
- **Back** from My registration pops to where it came from, else the event page.
- Strings in English and Gujarati; CLAUDE.md updated.

Tests: member model, hub entry shown and hidden, and journeys for the public page (registered, none, cancelled, refreshed after submitting, Back). All 1,976 tests pass; analyze, custom_lint, cspell and the naming guardrail are clean.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
