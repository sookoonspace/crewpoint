# Pull request #273: perf(registration): show the event from the first page, without App Check

- **State:** merged
- **Opened:** 2026-11-26 by sookoonspace
- **Closed:** 2026-11-26
- **Merged:** 2026-11-26
- **Branch:** `perf/event-page-embedded-view`
- **Labels:** enhancement
- **Link:** https://github.com/sookoonspace/crewpoint/pull/273

> Copy of the GitHub pull request, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## What

- `eventPageHtml` adds `<script id="cp-event" type="application/json">` to the first page of a shown event: the same public view `getEventPage` returns, through `jsonForScript` (escapes `<`, `>`, `&`, U+2028 and U+2029, so an organizer's text can't end the element). Drafts and unknown names get none, as before.
- The app reads it once on the web (`takeEmbeddedEvent` in `lib/app/core/web/embedded_event*.dart`, removing the element) through `embeddedEventSourceProvider`; `eventPageProvider` shows it at once when the slug matches, and otherwise calls `getEventPage`. Retry and later visits ask the server.
- CLAUDE.md describes the first page, the embedded view and the font trimming from #271.

## Why

The #240 re-measure after #271 (Fast 4G, 4× CPU): Flutter was running at 6.5 s, but the event appeared at about 12–13 s: 1.7 s loading the Firebase and reCAPTCHA scripts, 2 s of reCAPTCHA and the App Check exchange, then `getEventPage`. A browser that reCAPTCHA refuses also could not see the page at all, and the Firebase library waits a day before trying again. The details are already public on the first page. Registering and sign-in links still need App Check.

## Tests

- Server: the first page carries the view, parsing back equal, with a `</script>` in the title escaped; drafts and unknown names carry none (failed before).
- Journeys: the embedded view shows the event with no `getEventPage` call; a view for another slug is ignored and the server is asked (failed before).
- `flutter analyze`: no issues; `flutter test`: 1,817 passed; `npm run build` passes; `scripts/build_web.sh dev` builds.

Needs functions (`eventPageHtml`) then Hosting on dev; then re-measure.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
