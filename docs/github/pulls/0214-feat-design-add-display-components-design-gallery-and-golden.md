# Pull request #214: feat(design): add display components, Design gallery and goldens (#192)

- **State:** merged
- **Opened:** 2026-11-18 by sookoonspace
- **Closed:** 2026-11-18
- **Merged:** 2026-11-18
- **Branch:** `feat/design-components`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/214

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

Closes #192 (Spec #186).

## What
- **Components** in `lib/app/core/design/components/`, built only from tokens. They are plain widgets with no Riverpod or Firebase imports, and a test checks the imports.
  - Card, list row and row group.
  - Status chip, and a tag for labels that aren't a status.
  - Section header.
  - Stat card, plus a stat grid that drops columns as text grows.
  - Progress ring.
  - Avatar and avatar stack.
  - Empty, loading and error states.
  - Top bar.
- **Widget tests** for every component cover keys, semantics, the status icon and colour pairing, tag colours never matching status colours, 48 px tap targets and 200% text.
- **Design gallery** (dev build only): Profile → Dev Tools → Design gallery, at `/profile/dev-tools/design-gallery`. It shows every component in light, dark or 200% text.
- **Goldens:** 8 gallery sections × 3 variants, under a new `design` tag.
  - `dart_test.yaml` skips the tag locally.
  - `flutter.yml` runs it on every PR and uploads any differences.
  - The images were generated on Linux by the new **Design goldens** workflow (the `[update-goldens]` commit), not on a Mac. `scripts/update-design-goldens.sh` runs it.
  - The `screenshots` tag stays manual.
- **Guide:** `docs/design/design-system.md` explains the tokens, the colour rules and when to use each component, with the gallery's golden images as pictures.
- **Work Items copy:** `ai_specs/design-refresh-work-items.md` now ticks #191 and #192.

## Checks
- `flutter analyze` and `dart run custom_lint`: no issues.
- `flutter test`: 1623 passed.
- Naming guardrail: green.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
