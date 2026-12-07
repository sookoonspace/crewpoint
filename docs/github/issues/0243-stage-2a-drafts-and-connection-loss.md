# Issue #243: Stage 2A: Drafts and connection loss

- **State:** closed
- **Opened:** 2026-11-21 by sookoonspace
- **Closed:** 2026-11-26
- **Labels:** none
- **Link:** https://github.com/sookoonspace/crewpoint/issues/243

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Parent: #233

## What to build
Answers kept on the device as they are typed through `IDraftStore`, server drafts saved when connected, the "Saved" / "Not saved yet: no connection" indicator, and the offline Submit message through `IConnectivity`.

## Required context
- Spec #233 Req 23–25; Technical Decision 8; Testing Strategy 4 and 5.
- `IConnectivity` / `FirestoreConnectivity` (`core/services/connectivity.dart`); harness seams pattern.

## Acceptance criteria
- [x] `IDraftStore` saves, loads and clears one draft per event and person: browser storage on web, local storage on mobile; a memory fake in tests. Cleared once submitted (Req 23).
- [x] When connected, the draft is saved to the server (`registrations` document with status `draft`) after a few seconds without typing and on moving between sections; "Saved" or "Not saved yet: no connection" shows at the top (Req 24).
- [x] Offline, Submit shows "You're offline. Your answers are kept; submit when you're back online." A submission is never queued to send later (Req 25).
- [x] Reopening the form restores the newest of the device and server drafts.
- [x] Widget tests for the saved and offline indicators; robot journey: a draft survives a reload and a lost connection, and a double submit creates one registration.
- [x] Quality floor (Req 71): 48 px tap targets, readable at 320 px with 200% text, screen-reader labels, dark mode, status shown with icon and colour together, all text through `context.strings` (English and Gujarati ARB entries), general concepts through `event.words`; design system only (guard test passes); a `domain.feature.action` key on every new interactive widget.
- [x] `flutter analyze` (zero issues), `dart run custom_lint` and `flutter test` pass; no test initialises Firebase or touches a real project; naming guardrail passes.
- [x] Merges after green CI and the owner's go-ahead; reaches dev only with the owner's approval for that deploy; stg and prod are untouched. CLAUDE.md's Architecture section is updated for what landed.

## Covers
- User Stories: 2
- Requirements: 23, 24, 25
- Technical Decisions: 8
- Testing Strategy: 3, 4, 5
- Interview Ledger: L18, L30

## Blocked by
- #242
