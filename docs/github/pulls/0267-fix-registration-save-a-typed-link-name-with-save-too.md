# Pull request #267: fix(registration): save a typed link name with Save too

- **State:** closed
- **Opened:** 2026-11-25 by sookoonspace
- **Closed:** 2026-11-25
- **Branch:** `fix/registration-save-link-name`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/267

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

Event settings → Registration: the bottom **Save** now also saves a link name that was typed but not yet claimed.

- Changed settings save first (`saveRegistrationSettings`), then the link name (`claimEventSlug`); "Registration settings saved." shows once both are saved.
- A link name on its own enables Save, which claims it.
- A taken or invalid name shows beside the field, nothing else is lost, and Save stays on to retry.
- An emptied field is not a change: removing the link keeps its own button, because the link stops working.
- The "Save link name" button still works as before.

## Why

Found during the #240/#241 checks on dev: the owner typed `checks-2026`, set a deadline and pressed Save. The deadline saved, but `claimEventSlug` was never called (dev logs), so the event had no link and the page said it couldn't find the event.

## Tests

Two journeys in `registration_settings_journey_test` (both failed before the fix): a link name typed with other changes is saved by Save, and a link name typed alone is saved by Save, with a taken one shown and fixed. `flutter analyze`: no issues; `flutter test`: 1,810 passed.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## Comments

### sookoonspace on 2026-11-25

Merged to main as 7fdb612 during GitHub's outage (the squash landed, but the PR state didn't update). Closing to match.
