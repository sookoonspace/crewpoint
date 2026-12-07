# Pull request #140: feat(events): add custom field rules and roster filter indexes

- **State:** merged
- **Opened:** 2026-11-09 by sookoonspace
- **Closed:** 2026-11-09
- **Merged:** 2026-11-09
- **Branch:** `feat/fields-backend`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/140

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Part of #76 (server side). The fields screen, categories and roster filters follow.

## What changes
- **Field definitions:** `events/{id}/fields/{fieldId}` holds a label, type (text, number, date, single choice, multiple choice or yes/no), options, required, scope (participant or group), visibility (standard or private) and order.
  - Anyone in the event can read them, so they can fill them in. Only `event.manage` can create, change or delete them.
- **Answers:**
  - Standard answers go in `fields` on the participant or group, with `filterTags` (`fieldId=value`) for the roster to query, both bounded in size.
  - Private answers go in that record's `private/details`, so a crew lead who reads the roster never sees them.
  - Participants also take `categoryId`, the age band.
- **Groups:** `participants.edit` and the group's own linked adults can now update a group's `fields`, `filterTags` and `updatedAt` directly. Name and adults still go through the callables. A group's private answers follow the same rules as a participant's.
- **Indexes:** every combination of `groupId`, `categoryId` and `filterTags` with `sortName`. The roster can filter by any custom field without a new index per field.
- `deleteGroup` also removes the group's private answers.
- **Role matrix:** defining fields needs `event.manage`, and every role can read the definitions.

## Tests
- `npm test`: 965 passed. `npm run build` passes.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
