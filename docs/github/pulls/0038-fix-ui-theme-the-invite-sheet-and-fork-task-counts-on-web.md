# Pull request #38: fix(ui): theme the invite sheet and fork task counts on web

- **State:** merged
- **Opened:** 2026-08-21 by sookoonspace
- **Closed:** 2026-08-21
- **Merged:** 2026-08-21
- **Branch:** `fix/dark-mode-invite-code-and-web-task-counts`
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/pull/38

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Fixes #34. Fixes #35. Both were surfaced by the Wave 4 smoke passes and both
predate that wave.

## #34 — invite code invisible in dark mode

`add_member_sheet.dart` painted the code box with a hardcoded `AppColors.offWhite`
while the code text took `colorScheme.onSurface`. In dark mode that resolved to
near-white on near-white: the box rendered empty even though the code was present
and copyable. Exactly the failure CLAUDE.md warns about — "hardcoding a palette
constant in a widget defeats dark mode".

Every colour in the sheet now comes from the scheme. The light-mode rendering is
unchanged, because the tokens map onto the same constants in `AppTheme.light()`:

| was | now | light | dark |
| --- | --- | --- | --- |
| `AppColors.offWhite` (code box) | `surfaceContainerHighest` | offWhite | #252540 |
| `AppColors.lightGrey` (border, drag handle) | `outline` | lightGrey | #636E72 |
| `AppColors.charcoal` (Copy button) | `onSurface` | charcoal | offWhite |

The snackbar's `AppColors.sage` is deliberately left alone: `sage` is `secondary`
in both schemes, so it is theme-invariant and not a defect.

### Made testable first

No test could catch this because the sheet called `FirebaseFunctions.instance`
directly in `initState`. Added a `GenerateInviteCodeCall` seam — same shape as
`MarkTaskCompleteCall` in `TaskRepository` — so the sheet can be pumped without
Firebase, per the CLAUDE.md rule that a platform dependency gets a seam.

The new test was verified to fail against the old code: reintroducing the
hardcoded box colour fails the dark-mode and scheme-pairing cases while the
light-mode case still passes, reproducing the reported behaviour exactly.

## #35 — dashboard task-count badge stale on web

`eventTaskCountsProvider` read Drift and only Drift, with no `kIsWeb` fork. Drift
on web is Wasm/in-memory and nothing mirrors into it, so the counts never saw
server-side writes. The `done` transition made it visible: `updateStatus` routes
that through the `markTaskComplete` callable rather than a client write, so the
badge kept serving pre-completion counts and survived a reload.

Web now derives counts from `TaskRepository.watchTasksByEventId`, which already
forks to the raw Firestore stream. `_countByStatus` mirrors the DAO's tally so
both platforms count identically. Native is unchanged.

This one matters out of proportion to its size: the badge is what a tester checks
to confirm a callable worked, and it misreported a *successful* `markTaskComplete`
during the Wave 4 smoke.

### Sweep

`eventTaskCountsProvider` was the only Drift-only provider missing the fork —
`EventRepository`, `ChatRepository` and `ExpenseRepository` all have it.

One candidate left untouched: `ChatRepository.watchLastRead` guards on
`dao == null` but not `kIsWeb`, unlike `watchMessages` immediately above it. It
does mirror into Drift on web, so it may well be fine; flagged rather than changed
because it is unverified and out of scope here.

## Gates

`flutter analyze` No issues found! · `dart run custom_lint` No issues found! ·
`flutter test` 862 passed, 4 skipped. README test count updated 859 -> 862.


---

## Verification status

| | verified |
| --- | --- |
| #34 dark mode | ✅ by test, and the test is proven to fail against the old code |
| #35 native (unchanged path) | ✅ full suite green |
| #35 **web** | ⚠️ **not verified** |

`kIsWeb` is a compile-time `false` under `flutter test`, so the web branch this PR
adds is unreachable by the suite — the same blind spot that let #35 ship. Worth a
manual `flutter run -d chrome ... --dart-define=FLAVOR=dev`: complete a task and
confirm the dashboard badge moves, where before it stayed stale through a reload.
