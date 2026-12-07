# Issue #186: Design refresh

- **State:** closed
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-20
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/186

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Problem

CrewPoint looks dated. The owner describes the current look as "from old iOS (iPhone 3rd generation era)". The earlier refresh (`ai_specs/screen-design-refresh-spec.md`) covered only the five main tabs. Every screen added in Stage 1 (People, groups, Schedule, Agenda, Counts, Roles, Setup and others) was built to work, mostly from plain Material list tiles and dialogs, on a cream, sage and terracotta palette with Poppins headings. Styling is spread across `lib/app/core/constants/` (`AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppSizes` and more) and each screen's own widgets, so there is no single place to change the look.

Entering people is also slow. An organizer adds one participant at a time, choosing the group again for each person, so a family of five takes five trips through the person form. Each person's own answers (meal choice, shirt size and so on) are entered on that one-person form.

Stage 2 is about to add many more screens (registration, payments, receipts), which would inherit the current look if nothing changes first.

## Proposed Outcome

CrewPoint gets a clean, professional look ("not a candy store") from one central design system, laid out properly for phones and for laptops, and an organizer can enter a whole group with all its people and their answers from one screen.

The owner first approves the look from mockups saved in the repo, then the design system is built, then the new group screen in the new look, then every other screen. The owner's full dev test of Stage 1 happens once, on the new interface, and Stage 2 starts after.

## User Stories

1. As the owner, I want to see and choose a style direction from mockups before any code is written, so I know what I am getting.
2. As the owner, I want sample mockups of the most-used screens saved in the repo, so the agreed look is recorded.
3. As a developer, I want one central design system for colours, type, spacing and components, so the look is easy to manage and change.
4. As an organizer, I want to add a whole group, with every person in it, from one screen, so I do not repeat the form for each person.
5. As an organizer, I want each person's own answers (for example meal preference and shirt size) on that same screen, so everything about the group is entered at once.
6. As a group's linked adult, I want to add people to my own group and change their answers, so my group's details are right.
7. As an organizer on a laptop, I want layouts that use the space (a sidebar, a dashboard grid, list and detail), so heavy work is comfortable on the web.
8. As an organizer, I want to give my event an optional cover photo, so the event list and event home look finished.
9. As any user, I want every screen to look and behave consistently, in light and dark mode and at large text sizes.

## Requirements

### Order of work

1. The order is: mockups and the owner's choice of direction, then the design system, then the new group screen, then the remaining screens most-used first, then the owner's full Stage 1 test on dev, then Stage 2. [L1] [L8]
2. Stage 2 waits for at least the mockups, the design system and the group screen, so registration and payments are built in the new look from the start. [L8]
3. Each Work Item merges after CI and reaches dev only with the owner's approval for that deploy. Stg waits, and prod waits for the lawyer's approval of the privacy policy (Req 39 of Stage 1). [L8]

### Mockups

4. Mockups are static screens written as HTML and exported to PNG, kept in `docs/design/mockups/`: one HTML source and one PNG per screen, in light and dark. Phone mockups are 390 px wide. They use the same colour and type values the app will use. [L2]
5. All mockups are also published together as one private page that the owner can open on a phone and share. [L2]
6. Round 1: three style directions, each shown on the Event home only. [L2] [L9]
   - **Slate and sage:** white, slate grey text, and a deeper sage accent.
   - **Ink and indigo:** white, near-black text, and a muted indigo accent, like the MeetCraft reference without gradients.
   - **Warm neutral:** off-white, charcoal, and a toned-down terracotta accent.
   - Round 1 also shows two icon sets, Material Symbols Outlined and Lucide, and the owner picks one together with the style direction. [L20]
   - **Chosen:** Slate and sage, with Lucide icons. Round 2 and the design system tokens start from the values in `docs/design/mockups/round-1/event-home-slate-sage-lucide-{light,dark}.html`. [L22]
7. Round 2, in the chosen direction: nine phone screens, Home (event list), Event home, People (roster), New group, Person form, Schedule (day), Tasks, Budget and Create event (template picker). Also two laptop screens: the Event home dashboard and People as list and detail. [L2] [L6]
8. The Person form mockup covers every field type in use: text, the adult or child switch, a date, the group picker, single and multiple choice, yes or no, custom questions, a private section, the save bar and error states. Other forms (event details, expense, task, session) follow its pattern. [L2]
9. Every direction keeps: the CrewPoint name and logo shape, and Inter for text. [L9]
10. Every direction uses exactly one accent colour; status colours are used only for status (green for paid or done, amber for due, red for overdue); no gradients; no illustrations. The cream background is not kept. Poppins may be replaced (Inter throughout, or Inter Display for headings). [L9]
11. Chat, settings, roles, counts and other admin screens get no mockups; they follow the design system. [L2]
12. The reference shots the owner shared guide the feel only: the Dribbble wedding planner (soft cards, status chips, budget summary, a people picker with avatars and checks), the event booking app (photo-led cards, pill chips) and MeetCraft (white dashboard, stat cards, a segmented progress ring, tabs, a timeline). Their candy colours, gradients and illustrations are not used. [L9]

### Design system

13. The design system lives in `lib/app/core/design/` and is the only home of the look. [L3]
    - **Tokens:** colours for light and dark, the type scale, spacing, corner radius, shadows, motion (from `app_durations.dart`) and icons (from `app_icons.dart`). A brand colour or font is a one-line change. [L19]
    - **Theme:** `ThemeData` for light and dark is built only from the tokens, and so is the PDF export theme (`app_pdf_theme.dart`), so exported PDFs match the app. [L19]
    - **Components** (`lib/app/core/design/components/`): card, list row, status chip, section header, stat card, progress ring, avatar and avatar stack, buttons (primary, secondary, text, destructive), form fields (text, select, date, switch row, choice chips), sheet, dialog, empty state, loading state, error state and top bar.
14. Screens take every visual building block (cards, rows, chips, buttons, fields, sheets, dialogs, empty, loading and error states) from the design system, and every colour, font, spacing and radius from its tokens. Layout widgets (`Scaffold`, `Column`, `Row`, `ListView` and the like) are used directly. [L3] [L18]
15. `AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppSizes`, `AppDurations`, `AppIcons` and `wcag.dart`/`breakpoints.dart` move into `lib/app/core/design/` and the old files are deleted, so there is no second source. `app_pdf_theme.dart` moves too and reads the tokens. `app_assets.dart` (asset paths, not style) stays in `lib/app/core/constants/`. The last migration Work Item rewrites the "UI conventions" section of `CLAUDE.md`. [L3] [L19]
16. A guard test fails if code outside `lib/app/core/design/` uses any of: `Color(0x…)`, `Colors.…`, `GoogleFonts`, `fontFamily:`, a number other than `0` inside `EdgeInsets`, `SizedBox`, `BorderRadius` or `Radius`, or the plain Material visual widgets `Card`, `ListTile`, `Chip`/`ChoiceChip`/`FilterChip`/`InputChip`, `ElevatedButton`, `FilledButton`, `OutlinedButton` and `TextButton`. Calculated sizes (for example `maxWidth * 0.5`) are allowed. Exceptions are listed in the test. [L3] [L18]
17. The dev build has a "Design gallery" screen showing every component in light, dark and 200% text. [L3]
18. `docs/design/design-system.md` explains the tokens and when to use each component, with pictures. [L3]
19. The PNG mockups are the agreed look until a screen is built; after that the code is the source of truth. [L3]
20. One outlined icon set is used throughout, Lucide (chosen in Round 1, Req 6), reached only through icon tokens, so changing it is a one-file change. Motion is short and subtle. [L20] [L22]

### Layout

21. The look is the same on iOS, Android and web: CrewPoint's own style, not stock Cupertino or Material. Platform behaviours stay native: back swipe, date pickers and haptics. [L6]
22. Under 840 px: one column with bottom navigation. From 600 to 839 px the content is capped at a comfortable width and centred, as today. [L6] [L16]
23. From 840 px: a left sidebar replaces the bottom bar; the Event home is a dashboard grid (summary cards in two or three columns, the next sessions and open tasks side by side); People, Tasks and Budget are list and detail, where tapping a row opens it in a right-hand panel instead of a new page. [L6] [L17]
    - **Budget:** the summary and settle-up stay above the expense list; an expense opens on the right.
    - **Nothing selected:** the panel shows a quiet prompt, for example "Select a {participant} to see details".
    - **Routes:** the route stays the source of truth, so `people/:participantId` (and the task and expense routes) opens the list with that row selected, and back and shared links work.
    - **Narrowing:** below 840 px an open detail becomes a full page; widening returns to the split.
    - **Unsaved edits:** switching rows with unsaved edits in the panel asks first.
24. There is no separate admin website: it is the same app, laid out for the space. [L6]

### New group

25. The concept is a group (`GLOSSARY.md`); screens show the event's own word through `event.words` (for example "New family" at a convention, "New team" at a cricket tournament). In this Spec "family" is the convention's label, not a code term. [L4]
26. **Entry points:** [L4]
    - People gets a "+" menu with "Add person" and "Add {group}" for anyone holding `participants.edit`.
    - An existing group's sheet gets "Add people", which opens the same screen with the group already set.
    - A group's linked adult (who today sees only their own group's people on People, with no group sheet) gets a "Your {group}" header on People for each group they are linked to, with "Add people" and "Edit answers". They cannot create a group, rename it, change its adults, delete it or change its invitations, as today's rules require. [L11]
    - "Edit answers" opens the same screen in edit mode: the group's answers and one filled-in card per existing person. Organizers with `participants.edit` get "Edit answers" on the group sheet too. [L11]
27. **Top of the screen:** the group name, which is required, then the event's group-scope custom fields. When adding to an existing group, the name is shown and not edited here. [L4]
28. **One card per person,** containing: [L4] [L5]
    - Name, which is required, and an Adult or Child choice.
    - For a child: an optional birth date, which sets the age band.
    - For an adult: an optional email, kept in private details, which is what later links their account.
    - That person's participant-scope custom fields, shown in the card rather than behind "More".
29. **Answers:** [L5]
    - Choice questions show as tappable chips (for example `Veg · Jain · Non-veg` or `S · M · L · XL`), not dropdowns.
    - Required questions are marked, and Save points to any that are missing.
    - Private questions show only to someone allowed to read private details.
30. Every card after the first offers "Same answers as {previous name}", which copies every custom-field answer the person filling in the screen can see, standard and private, to that card; the person can then change what differs. It never copies name, adult or child, birth date or email. [L5] [L14]
31. **Rows:** when adding, the screen opens with two empty person cards. "Add another person" adds a card, and each card has a remove button. At most 20 people are saved at a time. A card left completely empty is ignored, not an error. A new group needs at least one named person; otherwise Save says "Add at least one person". [L4] [L14]
32. **Save:** one Save button creates the group (when new) through `saveGroup`, then saves the group's answers through `saveGroupAnswers`, then writes every person in one batch. A new group starts with no linked adults; adults are linked later by account linking or by an organizer in the group sheet. [L4] [L14]
33. **No duplicates:** each person and a new group get IDs when the screen opens, so retrying after a failure never creates duplicates. A retry repeats only the steps that did not succeed. [L4] [L14]
34. **On failure:** everything typed stays, and the message says what did not save. [L4]
    - **Offline:** saving needs a connection, for a new group and an existing one alike. Offline, Save shows "You're offline. Connect to save this {group}." and nothing typed is lost. [L10]
    - **While saving:** Save is disabled and shows progress, so a second tap does nothing. [L10]
35. **After saving:** the app returns to People filtered to that group and shows "{Group} added with N people" (in the event's words; when adding to an existing group, "N people added to {group}"). [L4]
36. Leaving with anything entered asks first, as the person form does. [L4]
37. Who answers now: an organizer, or the group's linked adult for everyone in their group. Either can later change the group's answers through "Edit answers" (Req 26). [L5] [L11]
38. Stage 2 self-registration reuses the same person cards; that registration form is not part of this Spec. [L1] [L5]
39. Existing rules apply unchanged: `participants.edit`, or `group.editOwn` for the adult's own group, writes participants and their private details; groups are written only by the group callables; adding plain members to a draft is still refused. Private details are written only by someone allowed to read them, except when adding a new person (as today). [L4]
40. The single-person form stays for quick edits and single additions, rebuilt in the new look. [L4]

### Cover photo

41. An event may have one optional cover photo, set from Event settings ("Cover photo") by someone with `event.manage`, chosen from the phone or computer. It can be replaced or removed. Removing it, or deleting the event, deletes the file from Storage. [L7] [L13]
42. **Upload:** the app shrinks the photo to at most 1,600 px on its long side (JPEG quality 85) before uploading. It is stored in Storage under the event, and anyone in the event can view it. [L7] [L13]
43. **Where it shows:** as a banner on the Event home and a thumbnail on the event list card, also offline on a cold start once it has loaded before. A replaced photo shows everywhere without a stale copy. [L7] [L13]
44. **With no photo:** a calm banner in the accent colour with the event's icon: the template's icon (a saved template uses its base template's), else the icon for the older `eventType`, else a plain event icon. There are no stock photos and no per-template default photos. [L7] [L21]

### Quality floor

45. Tap targets are at least 48 px, text scales to 200% without clipping, every screen works in dark mode, and status uses icon and colour together, never colour alone.
46. All text goes through `context.strings`, general concepts through `event.words`, and the naming guardrail still passes.

## Technical Decisions

1. Tokens are a `ThemeExtension` (or extensions) read through `Theme.of(context)`, so light and dark differ only in token values; `AppTheme.light()` and `AppTheme.dark()` are replaced by the design system's theme builder. [L3]
2. Components are plain widgets in `lib/app/core/design/components/` with no Riverpod or Firebase imports, so the gallery and tests render them alone. [L3]
3. The old constants are migrated screen by screen and deleted once nothing uses them; the guard test (Req 16) is switched on when the last screen moves, with a temporary list of not-yet-migrated files until then. [L3]
4. The group screen is one route under People with two modes: add (a new group, or new people for an existing group) and edit answers (an existing group's answers and people). Its source of truth is a local draft (group name, group answers, a list of person drafts with pre-generated IDs) held in a hand-written `Notifier` scoped to the screen, following `lib/app/core/providers.dart` conventions (no Riverpod codegen). [L4] [L11]
5. Saving a new group calls `MemberCalls.saveGroup` with the pre-generated group ID, then `ParticipantRepository.saveGroupAnswers`, then writes the participants and their `private/details` in one Firestore batch through `ParticipantRepository`, computing `sortName`, `filterTags` and `categoryId` the same way the person form does today (`custom_field.dart`, `category.dart`). Edit mode updates existing participants in the same batch shape. [L4] [L14]
6. Each step records when it succeeded, so a retry skips finished steps and repeats the rest with the same IDs. Before saving, the app checks it is online (an existing connectivity signal or a new seam), because an offline Firestore batch is queued and its `commit()` would not complete; offline, the draft is kept and nothing is sent. [L4] [L10] [L14]
7. The cover photo goes through the existing `IImageService` seam (`image_picker`, `FirebaseImageService`), extended for an event cover and picked with `maxWidth`/`maxHeight` 1600 and quality 85 (today's defaults are 512). [L7] [L13]
    - **Storage:** `events/{eventId}/cover.jpg`, with a new `storage.rules` match: read for anyone with a member document in the event, write and delete with `event.manage` (checked on the member document, not `memberIds`), JPEG, PNG or WebP, under 5 MB.
    - **Event field:** `cover: {path, updatedAt}`, with the download URL worked out in the app and `updatedAt` refreshing cached images. `createEvent` defaults are unchanged; a missing field means no photo.
    - **Drift:** the events table gains `cover_path` and `cover_updated_at` (schema v17 → v18, with `test/database/migration_v17_to_v18_test.dart`).
    - **Deletion:** removing the photo deletes the file; `deleteEvent` deletes `events/{eventId}/cover.jpg`.
    - **Web:** each project's Storage bucket gets a CORS setting allowing the web app to load images, a one-time checklist step for dev, stg and prod, checked on dev.
8. The three style directions differ only in token values, so the chosen direction becomes the token file. [L2] [L9]
9. Laptop layouts build on `ResponsiveShell` and `Breakpoints` (840 px), which move into the design system. List and detail is driven by the existing routes, so the selected row comes from the URL. [L6] [L17]

## Testing Strategy

1. Domain and state logic for the group screen (draft rules, empty-row skipping, the 20-person cap, "Same answers as", required-answer checks, retry without duplicates) is written test first, one behaviour at a time. [L4] [L5]
2. The group flow has robot journey tests in `test/journeys/` over the existing harnesses (`RolesHarness`, `FakeMemberCalls`, fake Firestore). They cover: an organizer adding a new group of several people with answers; adding people to an existing group; a linked adult adding to their own group and not seeing "Add {group}"; a linked adult and an organizer changing answers through "Edit answers"; "Same answers as" copying answers but not name, birth date or email; a failed batch kept intact and retried without duplicates; saving offline showing the message and keeping the draft; a second tap on Save doing nothing; closing dialogs and sheets with the keyboard up, and leaving mid-edit (the #185 crash); leaving with unsaved entries; and 375 px at 200% text in dark mode. [L4] [L5] [L10] [L11] [L14]
3. Every new interactive widget has a stable key named `domain.feature.action` (for example `people.groupEntry.addPerson`, `people.groupEntry.person.{index}.copy`, `people.groupEntry.save`).
4. The cover photo has its own Storage rules test, built like `functions/test/imports/importRules.test.ts`, run for each of the twelve preset roles: everyone in the event reads; only `event.manage` holders upload, replace and delete; outsiders and signed-out users do nothing; a file of 5 MB or more, or a non-image, is refused. `functions/test/roleMatrix.test.ts` covers Firestore only and is not changed for this. Existing participant and group rules tests keep passing unchanged. [L7] [L12]
5. Design-system components have widget tests. The Design gallery has golden tests in light, dark and 200% text under a new `design` tag that CI runs on every PR. Inter (and any heading font) is bundled as a font asset with runtime font fetching turned off in tests, and the golden images are generated on Linux (a script or CI job), not on a Mac. The existing `screenshots` tag stays manual. [L3] [L15]
6. The guard test (Req 16) is a plain Dart test in `test/`, like the naming guardrail. [L3]
7. The cover photo is tested through a fake `IImageService`, including the no-photo banner icon fallbacks and the v17 → v18 migration; no test touches real Storage. The existing rule that tests never initialise Firebase still holds. [L7]
8. Every redesigned screen keeps its existing journey tests passing, updating selectors only where a widget's key must change.
9. `flutter analyze`, `dart run custom_lint`, `flutter test`, `npm run build` and `npm test` pass for each Work Item, as relevant to the change.

## Out of Scope

- Stage 2 self-registration, payments and receipts, which will reuse the person cards. [L1] [L5]
- Custom fields that apply only to some people, for example shirt size for children only. [L5]
- Duplicate detection against other groups, which belongs to Stage 2. [L4]
- Photos of people, galleries and photo sharing. Profile photos are unchanged. [L4] [L7]
- A separate admin website. [L6]
- Saving a group offline to sync later. [L10]
- Choosing a new group's linked adults on the group screen. [L14]
- Changing the app icons, unless the chosen direction needs it; that would be a separate small item. [L9]
- Mockups for chat, settings, roles, counts and other admin screens. [L2]

## Follow-Ups

- Custom fields that apply only to some people (by category or adult or child). [L5]
- App icons, if the chosen direction needs new ones. [L9]

## Notes

- Reference shots: dribbble.com/shots/23844128 (Wedding planner mobile application), dribbble.com/shots/25585528 (Event Booking App), dribbble.com/shots/27190517 (Event Planner Dashboard Design, MeetCraft). [L9]
- The crash fixed in #185 (a disposed text controller in the group name dialog) shows the group entry path needs robot coverage of keyboard and dialog lifecycles.

## Interview Ledger

<details>
<summary>Show Interview Ledger</summary>

## Records

### L1

Status: current

Question: How should the redesign and adding a whole group fit together?

Recommended Answer:
- One Spec, "Design refresh": the look first, then group entry as the first screen built in the new look, then every other screen most-used first.
- Each step is its own Work Item, tested on dev before the next.

Answer: Yes, one Spec, look first. Save a few UI samples for the most-used screens in the docs folder, and have a central design system so it is easy to manage.

Decision: One Spec, look first, then group entry in the new look, then the remaining screens. Mockups are saved in `docs/`, and there is one central design system.

Reason: Building group entry in today's look and restyling it later would build it twice. The first real screen proves the components.

### L2

Status: current

Question: What should the samples be, and which screens?

Recommended Answer:
- Static HTML mockups exported to PNG in `docs/design/mockups/`, one HTML and one PNG per screen, at 390 px, in light and dark, using the app's real colour and type values. Also published as one private page.
- Screens: Home (event list), Event home, People (roster), New group, Schedule (day), Tasks, Budget, Create event (template picker).
- Round 1: two or three style directions on the Event home only. Round 2: every screen in the chosen direction.
- No mockups for chat, settings, roles, counts and other admin screens.

Answer: Yes, and we need a form as well.

Decision: As recommended, plus a ninth phone mockup: the Person form, covering every field type (text, adult or child, date, group picker, single and multiple choice, yes or no, custom questions, private section, save bar, error states). Other forms follow its pattern.

### L3

Status: current

Question: What should the central design system be?

Recommended Answer:
- One home: `lib/app/core/design/` with tokens (light and dark colours, type scale, spacing, radius, shadows, motion), a theme built only from them, and components in `design/components/`: card, list row, status chip, section header, stat card, progress ring, avatar and avatar stack, buttons (primary, secondary, text, destructive), form fields (text, select, date, switch row, choice chips), sheet, dialog, empty, loading and error states, top bar.
- `AppColors`, `AppTypography` and the other constants move into the tokens and are deleted.
- A guard test fails on hard-coded colours, fonts or raw sizes outside `design/`.
- A "Design gallery" screen in the dev build, `docs/design/design-system.md`, and screenshot tests of the gallery.
- Mockups are the agreed look until a screen is built; then code is the source of truth.

Answer: yes

Decision: As recommended.

Negative Requirements:
- No second source of style values outside `lib/app/core/design/`.

### L4

Status: current

Question: What exactly does the New group screen do?

Recommended Answer:
- Entry: a "+" menu on People with "Add person" and "Add {group}" for `participants.edit` holders; "Add people" on an existing group's sheet; a group's linked adult gets only "Add people" for their own group and cannot create groups.
- Top: group name (required) and group-scope custom fields.
- One row per person: name (required), Adult or Child, birth date for a child (optional; sets the age band), email for an adult (optional, private; links their account later).
- Starts with two empty rows, "Add another person", remove per row, at most 20 per save, completely empty rows ignored.
- One Save creates the group and then everyone in one batch. IDs are fixed when the screen opens, so retries never duplicate. On failure everything typed stays and the message says what did not save. Afterwards it returns to People filtered to the group with "{Group} added with N people".
- Leaving with unsaved rows asks first.
- Not included: import, duplicate detection against other groups (Stage 2), photos.

Answer: yes

Decision: As recommended. The screen title and labels use the event's word for group.

### L5

Status: current

Question: How do per-person answers (meal choice, shirt size and so on) work on the group screen, and who answers?

Recommended Answer:
- Each person is a card with their questions shown inline, not behind "More". Choices are tappable chips, not dropdowns. Required questions are marked and Save points to missing ones. Private questions show only to those allowed to read private details.
- Each card after the first has "Same answers as {previous name}".
- Now: the organizer or the group's linked adult answers for everyone in the group; the linked adult can change answers later from the group sheet.
- Later (Stage 2, not this Spec): groups answer for themselves through the registration link, reusing the same cards.
- Not included: questions that apply only to some people.

Answer: Yes, I like it. (The owner first asked that each person gets to choose their own answers, for example meal preference and shirt size.)

Decision: As recommended.

### L6

Status: current

Question: How should the redesign handle web and tablet?

Recommended Answer:
- The same look on iOS, Android and web, CrewPoint's own style, with native platform behaviours (back swipe, date pickers, haptics).
- Under 600 px: one column, bottom navigation.
- From 840 px: a left sidebar; the Event home as a dashboard grid; People, Tasks and Budget as list and detail.
- Mockups add two laptop screens: the Event home dashboard and People list and detail.
- No separate admin website.

Answer: Yes, do the laptop layout too.

Decision: As recommended.

### L7

Status: current

Question: Should events get a cover photo?

Recommended Answer:
- Optional, set from Event settings by anyone who can manage the event; resized to about 1,600 px before upload; stored under the event in Storage; readable by anyone in the event.
- Shown as a banner on the Event home and a thumbnail on the event list card.
- With no photo: a calm accent-coloured banner with the event's icon. No stock photos, no per-template defaults.
- Not included: galleries, photo sharing, profile photo changes.

Answer: Yes, include the cover photo.

Decision: As recommended.

### L8

Status: current

Question: When does this happen, compared with the owner's full dev test of Stage 1 and Stage 2?

Recommended Answer:
- Order: mockups and choice, design system and gallery, group entry in the new look, the remaining screens most-used first, then the owner's full Stage 1 dev test on the new interface, then Stage 2.
- Stage 2 waits for at least the first three steps.
- Unchanged: merge after CI, dev deploys only with approval, stg waits, prod waits for the lawyer.

Answer: Yes, that order works.

Decision: As recommended.

Reason: Testing now would mean retesting every screen after the redesign, which changes no data or permissions apart from the cover photo and the group save.

### L9

Status: current

Question: What must the style directions keep, and what can change?

Recommended Answer:
- Keep: the CrewPoint name and logo shape, and Inter for text.
- Free: the palette (the cream background goes), the heading font (Poppins may go), the accent.
- Three directions on the Event home: Slate and sage; Ink and indigo; Warm neutral.
- All three: exactly one accent colour, status colours only for status, no gradients, no illustrations.
- App icons change only if the chosen direction needs it, as a separate small item.

Answer: Yes, it works.

Decision: As recommended. The owner wants a clean, professional look and not a "candy store", guided by three Dribbble references (a wedding planner app, an event booking app, the MeetCraft event planner dashboard).

Negative Requirements:
- No gradients, no illustrations, no more than one accent colour.

### L10

Status: current

Question: What happens when someone taps Save on the group screen with no connection, or taps it twice?

Recommended Answer:
- Saving needs a connection for a new group and an existing one alike: "You're offline. Connect to save this {group}." and everything typed stays.
- Save is disabled with progress while saving.

Answer: Needs a connection (as recommended).

Decision: As recommended.

Reason: A new group cannot be created offline (the group step is a callable), and an offline Firestore batch never completes, so the screen would wait forever.

Negative Requirements:
- No offline queueing of group saves.

### L11

Status: current

Question: How does a group's linked adult (no `participants.edit`) add people and change their group's answers, given they have no group sheet today?

Recommended Answer:
- People shows a "Your {group}" header per linked group, with "Add people" and "Edit answers", both opening the group screen; "Edit answers" fills in the existing people's cards.
- Organizers get "Edit answers" too.
- No renaming, adults, deletion or invitations for linked adults.

Answer: Header + group screen (as recommended).

Decision: As recommended. The group screen has an add mode and an edit-answers mode.

### L12

Status: current

Question: How are the cover photo's Storage rules tested, since the role matrix covers Firestore only?

Recommended Answer: Its own Storage rules test like `importRules.test.ts`, for each of the twelve preset roles, plus file type and size checks.

Answer: Yes, own test.

Decision: As recommended.

### L13

Status: current

Question: What does the event record for its cover, is it available offline, and what happens to the file on removal?

Recommended Answer:
- `cover: {path, updatedAt}`; the app works out the download URL.
- Mirrored into Drift (v17 → v18) so thumbnails show on an offline cold start.
- Removing the photo or deleting the event deletes the file.
- Pick at 1600 px, quality 85; JPEG, PNG or WebP under 5 MB; read checked on the member document; Storage CORS set per project for web.

Answer: Path + updated time; yes, store locally; delete the file.

Decision: As recommended.

### L14

Status: current

Question: What does "Same answers as" copy, who are a new group's linked adults, can a new group be empty, and how are group answers saved?

Recommended Answer:
- "Same answers as" copies every answer the person filling in the screen can see, standard and private; never name, adult or child, birth date or email.
- A new group starts with no linked adults.
- A new group needs at least one named person.
- Save order: group, then group answers (`saveGroupAnswers`), then the people batch; a retry repeats only unfinished steps.

Answer: All visible answers; none at first; need one person.

Decision: As recommended.

### L15

Status: current

Question: Should CI compare the Design gallery against saved screenshots?

Recommended Answer: Yes: a `design` tag run in CI, fonts bundled, goldens generated on Linux; the `screenshots` tag stays manual.

Answer: Yes, gallery in CI.

Decision: As recommended.

### L16

Status: current

Question: How do screens 600–839 px wide look?

Recommended Answer: Phone layout with bottom navigation, content capped and centred, as today.

Answer: Phone layout, wider.

Decision: As recommended.

### L17

Status: current

Question: On a laptop, what is Budget's list and detail, and how does the detail panel behave?

Recommended Answer:
- Budget: expense list, expense opens on the right; summary and settle-up stay above the list.
- Nothing selected: a quiet "Select a {participant} to see details".
- Routes select the row, so shared links work; below 840 px the detail becomes a full page; switching rows with unsaved edits asks first.

Answer: Expenses → expense; yes, as described.

Decision: As recommended.

### L18

Status: current

Question: What exactly does the design guard test flag?

Recommended Answer: `Color(0x…)`, `Colors.…`, `GoogleFonts`, `fontFamily:`, non-zero numbers in `EdgeInsets`, `SizedBox`, `BorderRadius`, `Radius`, and plain Material visual widgets (`Card`, `ListTile`, chips, buttons). Layout widgets and calculated sizes are allowed.

Answer: Precise list.

Decision: As recommended.

### L19

Status: current

Question: What happens to the other files in `lib/app/core/constants/`?

Recommended Answer: Durations and icons become tokens; the PDF theme reads the tokens so PDFs match the app; `app_assets.dart` stays; `CLAUDE.md` "UI conventions" is rewritten in the last migration Work Item.

Answer: Three move, assets stay.

Decision: As recommended.

### L20

Status: current

Question: Which outlined icon set does CrewPoint use?

Recommended Answer: Material Symbols Outlined.

Answer: Decide at mockups.

Decision: Round 1 mockups show Material Symbols Outlined and Lucide; the owner picks one with the style direction. Icons are reached only through icon tokens.

### L21

Status: current

Question: Which icon shows on the banner when an event has no cover photo?

Recommended Answer: The template's icon (a saved template uses its base template's), else the older `eventType` icon, else a plain event icon.

Answer: Template, then old type.

Decision: As recommended.

### L22

Status: current

Question: Which Round 1 style direction and icon set does CrewPoint use?

Recommended Answer: Slate and sage. Warm neutral's terracotta accent sits close to the red Overdue colour, so unread badges and accent chips read as warnings on every screen; sage's nearness to the green Done colour is milder and the cooler palette fits "clean, professional, not a candy store".

Answer: Slate and sage, with Lucide icons. (The owner weighed Slate and sage against Warm neutral.)

Decision: Slate and sage with Lucide. Round 2 mockups and the design system tokens start from the `:root` values in `docs/design/mockups/round-1/event-home-slate-sage-lucide-{light,dark}.html`. Status colours stay as shown. App icons do not need to change.

</details>

## Comments

### sookoonspace on 2026-11-20

Every Design-refresh Work Item (#189–#208) is merged and deployed to dev Hosting (a9a5d3c). The owner checked the new interface on dev on 2026-11-20 and approved moving to Stage 2.
