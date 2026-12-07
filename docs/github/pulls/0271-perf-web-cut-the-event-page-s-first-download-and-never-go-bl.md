# Pull request #271: perf(web): cut the event page's first download and never go blank

- **State:** merged
- **Opened:** 2026-11-25 by sookoonspace
- **Closed:** 2026-11-25
- **Merged:** 2026-11-25
- **Branch:** `perf/event-page-first-load`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/271

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

Items 1 and 2 from the #240 checks (`docs/testing/load-baselines.md`, Findings):

- **Inter fonts trimmed** (`assets/fonts/`): Inter and Inter Display cut to Latin, accented Latin, punctuation, currency, arrows, math and technical signs, without hinting: about 410 → 186 KB each, 192 → 84 KB compressed, so about 650 KB less on a first visit. The command is beside them in `pubspec.yaml`; the full files are in git history. Other scripts fall back to system fonts, and Gujarati has its own.
- **Unused icon fonts dropped from the web build**: `lucide_icons_flutter` declares six weighted fonts (Lucide100 to Lucide600) that the web engine downloads before the first frame, although `CpIcons` uses only the plain `Lucide` font. `scripts/build_web.sh` now runs `tool/trim_web_fonts.dart`, which removes them from `FontManifest.json` and the build (3.1 MB raw, about 1.16 MB compressed). `test/design/unused_fonts_test.dart` fails if code uses one.
- **The first page stays visible**: `#cp-ssr` is now fixed above Flutter's canvas with its own background, until the event page removes it with the event (or its error) on screen. Before, the canvas covered it within seconds and a slow phone stayed blank until the app was ready.
- `docs/ops/app-check-and-public-pages.md`: set the web app's reCAPTCHA minimum score to 0.1 per project (done on dev).

## Tests

- New server test: the first page's `#cp-ssr` is fixed, full-window, on top and scrollable (failed before).
- New Flutter tests: no code uses the dropped icon weights; the build runs the trim.
- `flutter analyze`: no issues; `flutter test`: 1,815 passed; `npm run build` passes; `eventPage.test.ts` 12 passed.
- `scripts/build_web.sh dev` builds and reports "Removed 6 unused font families (3086 KB)".

Needs a functions deploy (eventPageHtml) and a Hosting deploy to dev; then re-measure.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
