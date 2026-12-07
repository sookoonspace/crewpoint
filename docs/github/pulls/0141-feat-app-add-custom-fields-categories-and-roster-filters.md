# Pull request #141: feat(app): add custom fields, categories and roster filters

- **State:** merged
- **Opened:** 2026-11-09 by sookoonspace
- **Closed:** 2026-11-09
- **Merged:** 2026-11-09
- **Branch:** `feat/fields-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/141

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #76 (app side; the server side was #140).

## What changes
- **Fields screen** (`fields`, linked from Event settings, needs `event.manage`):
  - Add, edit or delete custom fields: a question, an answer type (text, number, date, one choice, several choices, yes or no), choices, required, per person or per group, and standard or private.
  - Categories with optional ages, a "counts as a child" flag, and a one-tap Child (up to 17) and Adult (18 and up) preset.
- **Answers:**
  - **On the participant screen:** standard answers sit on the person, with filter tags, and private ones in their private document. Required answers are checked before saving, and the form keeps what was typed.
  - **In the group sheet:** organizers answer group questions, and a linked adult can open the sheet from the roster to answer their own group's questions only.
  - Anyone who may not read private details never sees or writes them, except when adding someone new, so an existing private answer can't be overwritten blind.
- **Categories (Req 42):**
  - The category is worked out from the private birth date on the event's first calendar day. Anyone 17 on that day is a child, and 18 an adult.
  - The category and the child flag are saved with the person, so reports and the roster can show the age band without reading the birth date (Z-01).
  - Without a matching age rule, it is picked by hand.
- **Roster:** each person shows their group and age band. Filters cover group, category and standard choice or yes/no answers, combined with name search. Private answers never offer a filter.
- **Pure, unit-tested rules:**
  - Age on a date, including 29 February birthdays.
  - Category rules and the 17/18 boundary.
  - Answer checks for each type.
  - Filter tags.

## Bugs caught by the new tests
- At 200% text, the field editor's type dropdown and buttons overflowed. Dropdowns now expand to fit, and the buttons wrap.
- The start date was read as a local time, so in a US time zone 3 July became the evening of 2 July and the age boundary moved by a day. It now uses the event's calendar date.
- An empty-state string used a banned word (GE-05). It now says "a diet or a T-shirt size".

## Tests
- Journeys: GE-04 adding a field, the Child and Adult preset, no access, the 17/18 boundary on the screen, GAP-WED-14 answers saved standard and private, a required answer kept on failure, Z-01 age bands and filters, a crew lead not seeing private answers, a linked adult answering group questions, 200% text in dark mode.
- `flutter analyze` and `custom_lint` are clean. `flutter test`: 1,272 passed. Acceptance shows the same 6 known gaps.

GE-04 also needs counts and exports, and Z-01 needs reports (#77), so neither joins the finished list yet.

## Not deployed
Ask before dev.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
