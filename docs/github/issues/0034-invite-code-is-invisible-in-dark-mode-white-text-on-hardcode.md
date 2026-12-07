# Issue #34: Invite code is invisible in dark mode (white text on hardcoded off-white box)

- **State:** closed
- **Opened:** 2026-08-18 by sookoonspace
- **Closed:** 2026-08-21
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/issues/34

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

The invite code returned by `generateInviteCode` is rendered white-on-off-white in dark mode, so the code box appears completely blank. The code is present and correct — it is only invisible.

Found during the Wave 4 web smoke (#21 / PR #33). **Not a Wave 4 regression** — that commit touched only `functions/`, `docs/`, and `README.md`.

## Cause

`lib/app/features/dashboard/presentation/widgets/add_member_sheet.dart:186-206` — the container hardcodes a light surface while the text takes a themed colour:

```dart
decoration: BoxDecoration(
  color: AppColors.offWhite,          // hardcoded light, ignores theme
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: AppColors.lightGrey),
),
child: Text(
  _code!,
  style: Theme.of(context).textTheme.displaySmall?.copyWith(
    letterSpacing: 10,
    fontWeight: FontWeight.w700,
    color: Theme.of(context).colorScheme.onSurface,   // themed -> white in dark mode
  ),
),
```

In dark mode `onSurface` resolves to near-white, painted on `AppColors.offWhite`. This is the exact failure mode CLAUDE.md warns about: *"hardcoding a palette constant in a widget defeats dark mode."*

The surrounding `Copy` button has the same smell — it pins `foregroundColor: AppColors.charcoal` and `side: BorderSide(color: AppColors.lightGrey)` (`:224-225`) — so it is worth fixing the whole sheet rather than just the one container.

## Reproduce

1. Run the app in **dark mode** (web or mobile).
2. Open any event → **Invite Members** (or the "Share invite" action on the event-created snackbar).
3. Wait for `generateInviteCode` to return.

**Expected:** the six-character code is legible.
**Actual:** an empty white rounded box. The subtitle "Tap code to copy • Expires in 24 hours" renders normally below it.

The code really is there — tapping **Copy** and reading the clipboard returned `ZUPQ8D` on the run that produced this report.

## Suggested fix

Read both colours from the theme so they move together, e.g. `colorScheme.surfaceContainerHighest` for the box with `colorScheme.onSurface` for the text, or keep `offWhite` and pin the text to a dark token. Either works; what must not survive is one themed colour paired with one hardcoded one.

## Worth a test

No widget test would have caught this — the code is in the tree and findable by key, just invisible. A golden test of the invite sheet in dark mode would, and the repo already runs goldens via `flutter test --tags screenshots`.
