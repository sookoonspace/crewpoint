# Pull request #290: feat(registration): accept waitlist offers and manage the waitlist

- **State:** merged
- **Opened:** 2026-11-27 by sookoonspace
- **Closed:** 2026-11-27
- **Merged:** 2026-11-27
- **Branch:** `feat/waitlist-offers-app`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/290

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #248. The app half; the server half was #289.

## What

- **My registration:** when a place is on offer, a card above the status says "A place is available for your {group} until …" (in the event's time zone, the event's own word for the group).
  - **Accept** confirms.
  - **No thanks** asks first ("Give up this place?") and then gives it up.
  - A late answer says the offer has run out, and the page refreshes.
  - `getMyRegistration` now returns `offerExpiresAt`.
- **Waitlist screen** (`waitlist`, hub entry for `registrations.manage`), from a new **`getWaitlist`** callable. It shows:
  - places used and held;
  - how far over a lowered capacity the event is ("Nobody is removed");
  - a note after the deadline that places are offered only by hand;
  - the waiting groups in queue order, each with its number, name, size, and a status tag with an icon. A group with no offer has **Offer a place**, enabled only when it fits; an open offer shows its expiry with **Extend** (24, 48 or 72 hours) and **Withdraw** (confirmed).
  - `getWaitlist` never returns people's names.
- **Snack bars** on this screen replace each other instead of queuing.
- **Strings:** in English and Gujarati (ARB), using the approved words: Waitlist is રાહ યાદી and Cancel is રદ કરો. CLAUDE.md is updated.

## Tests

- **Robot journey (User Story 10):** a full event waitlists the family, a cancellation offers the place, and they accept.
- Also on my registration:
  - No thanks with its confirm and Keep my place;
  - an expired offer;
  - the card at 320 px with 200% text in dark mode.
- Waitlist journeys:
  - places and queue order, with Offer a place disabled for a group that doesn't fit;
  - offer by hand, extend and withdraw;
  - no room;
  - over capacity;
  - access and the hub entry;
  - 320 px with 200% text in dark mode.
- Domain: free places, over capacity, fit, and when an offer counts as open.
- Server: `getWaitlist` (places, queue, permission) and my registration's `offerExpiresAt`.
- `flutter test`: 1,925 passed. `npm test`: 1,702 passed. `flutter analyze`, `dart run custom_lint`, cspell and the naming guardrail pass.
- **B-12** stays PARTIAL only for walk-ins at the door (Stage 5). The report is regenerated: 72 finished scenarios are green, and the same 11 planned gaps fail.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
