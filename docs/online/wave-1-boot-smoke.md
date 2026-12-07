# Wave 1 boot smoke — CrewPoint

CrewPoint · Spec #16 · Work Item #17

> Copy of the page "Wave 1 boot smoke — CrewPoint"
> (<https://claude.ai/artifact/WRsDX2y7FcapH2UAHqPPrL>), last updated Aug 10,
> 2026. On the page the checklists were tick boxes.

**Gate met — all three platforms passed 9a and 9b.** Wave 1 is complete and open as PR #26. This page stays as the record of what was checked; the same steps apply to Wave 2.

| Check | Result |
| --- | --- |
| Branch | `chore/dependency-refresh` |
| Commit | `d63a045` |
| `flutter analyze` | No issues found |
| `dart run custom_lint` | No issues found |
| `flutter test` | 849 pass · 4 skip |
| Platform smoke | 3 / 3 passed |

**Requirement 5 — the gate is all-or-nothing.** Two platforms passing and one failing does not partially land. The whole wave commit is reverted, and the platform-specific fix returns later as its own commit. Do not patch a fix onto a half-landed wave — that is precisely the attribution the four-wave structure exists to protect.

## Platform 1: iOS

iPhone 16e · iOS 26.3 · already booted

```
flutter run -d 1777B38A-E440-4E62-B262-8D35D6EEC9B0 \
  --flavor dev -t lib/main.dart \
  --dart-define-from-file=.env.dev --dart-define=FLAVOR=dev
```

**9a — signed out**

- [ ] Build completes and the app launches
- [ ] First frame renders with **no red error screen**
- [ ] The auth gate renders

**9b — signed in**

- [ ] Sign in with **one** provider (Google or Apple — either satisfies the boot gate)
- [ ] **Home** renders
- [ ] **Tasks** renders
- [ ] **Chat** renders
- [ ] **Budget** renders
- [ ] **Profile** renders

## Platform 2: Android

Pixel 7 Pro · no emulator running yet

```
# no Android emulator is currently booted — start one first
flutter emulators --launch Pixel_7_Pro

flutter run -d emulator-5554 \
  --flavor dev -t lib/main.dart \
  --dart-define-from-file=.env.dev --dart-define=FLAVOR=dev
```

**9a — signed out**

- [ ] Build completes and the app launches
- [ ] First frame renders with **no red error screen**
- [ ] The auth gate renders

**9b — signed in**

- [ ] Sign in with **Google** (Apple-on-Android config is unconfirmed — see Spec requirement 11)
- [ ] **Home** renders
- [ ] **Tasks** renders
- [ ] **Chat** renders
- [ ] **Budget** renders
- [ ] **Profile** renders

## Platform 3: Web

Chrome 151 only · requirement 13

```
# web takes no --flavor flag; FLAVOR comes from the dart-define
flutter run -d chrome -t lib/main.dart \
  --dart-define-from-file=.env.dev --dart-define=FLAVOR=dev
```

**9a — signed out**

- [ ] Build completes and the app launches
- [ ] First frame renders with **no red error screen**
- [ ] The auth gate renders
- [ ] Browser console shows no uncaught exception on load

**9b — signed in**

- [ ] Sign in via popup (if the browser blocks it, allow popups for localhost and retry)
- [ ] **Home** renders
- [ ] **Tasks** renders
- [ ] **Chat** renders
- [ ] **Budget** renders
- [ ] **Profile** renders

## Not gating: Wave 1 risk spots

Cheap, targeted, worth doing. The boot smoke above is the Spec's gate and it is generic — it would pass even if a Wave 1 upgrade broke something. These five checks hit the exact surfaces this wave changed. They are **not** gate requirements, so a failure here is a bug to fix rather than an automatic revert, but each is a minute's work.

Run on iOS or Android:

- [ ] **Share an invite code.** Event → add member → Share. The share sheet must open with the invite text. (share_plus 10 → 13, rewritten call site)
- [ ] **Export a budget CSV.** Open the file: header row intact, commas and quotes escaped, lines end with `\n`. (csv 6 → 8, library rewritten)
- [ ] **Check the Profile version row.** It must show a real version, not blank. (package_info_plus 8 → 10)
- [ ] **Sign out and back in.** Exercises the secure-storage seam. (flutter_secure_storage 9 → 11)
- [ ] **Glance at heading type.** Headings should be Poppins and body Inter — a system-font fallback means the font load broke. (google_fonts 6 → 8)

## If any platform fails

Revert the whole wave rather than patching it. The commit is not pushed, so this is local and clean:

```
git revert d63a045
```

Then report which platform failed and what it showed. The fix returns as its own commit and the wave is re-run from a known state.

## If all three pass

Wave 1's gate is met. Push the branch and open a PR against `main` with a release-drafter label, then Wave 2 (`go_router` 14 → 17) is unblocked.

---

**One correction to the Spec.** Requirement 9b says "all four bottom-nav / rail destinations". The shell actually has **five** — Home, Tasks, Chat, Budget, Profile (`lib/app/core/widgets/responsive_shell.dart`). All five are listed above, so the gate is satisfied either way, but requirement 9b should be corrected before Wave 2 reuses it.
