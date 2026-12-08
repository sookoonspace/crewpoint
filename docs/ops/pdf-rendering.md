# Server PDF rendering

Spec #321 Requirement 54, Technical Decision 7; work item #324.

Receipts (#332) and finance reports (#337) are HTML templates printed to PDF by headless Chromium in a Cloud Function, because the app's Dart PDF library cannot shape Gujarati conjuncts (#29). This page records the renderer, how it was measured on dev, and how to run the prototype again.

## The renderer

- `functions/src/pdf/renderPdf.ts`: `renderPdf(html, options)` takes a whole HTML document and returns the PDF bytes (Letter by default; a template's `@page` rule wins). One browser is kept per instance and reused; each render opens and closes its own page. `closePdfBrowser()` shuts it.
- **Chromium:** `puppeteer-core` 25.19.0 driving `@sparticuz/chromium` 158.0.0, a Chromium build for serverless Linux that unpacks itself into `/tmp` on first use. Both packages are ES modules only; Node 22 loads them with `require`, taken from Node's own `module` built-in so Jest never tries to.
- **Fonts:** templates never rely on system fonts. `pdfFontCss()` (`functions/src/pdf/fonts.ts`) gives `@font-face` rules carrying Inter (Latin) and Noto Sans Gujarati (Gujarati) as data URLs, and `PDF_FONT_STACK` puts Inter first and Gujarati as the fallback. The fonts are copied from the app's `assets/fonts/` into `functions/fonts/` by `npm run gen:fonts`, with their OFL licences; a test fails when the copy falls behind.
- `functions/src/pdf/pdfInspect.ts`: `pdfPageCount` and `pdfFontNames` read a PDF's page and font dictionaries, for tests and the prototype's report.

## The prototype function

`renderPdfPrototype` (`functions/src/pdf/pdfPrototype.ts`) renders an English receipt, a Gujarati receipt and a one-page finance report (`functions/src/pdf/samples.ts`), saves them to Storage as `pdfPrototype/receipt-en.pdf`, `receipt-gu.pdf` and `report.pdf`, and returns what it measured: whether it started the browser (cold), the browser's start time, each render's time, size, pages and fonts, the container's peak memory (read from the cgroup every 25 ms) and Node's own memory.

- HTTPS, `invoker: "private"`: only project accounts with the Cloud Run invoker role reach it. It answers 404 on any project but `crewpoint-dev` and `demo-` projects.
- `storage.rules` gives clients no access to `pdfPrototype/` (the closing deny; `functions/test/pdf/pdfPrototypeRules.test.ts`). Open the files from the Firebase console, Storage.
- Run it:

  ```bash
  URL=$(gcloud functions describe renderPdfPrototype --region us-central1 --project crewpoint-dev --format 'value(serviceConfig.uri)')
  curl -s -H "Authorization: Bearer $(gcloud auth print-identity-token)" "$URL" | jq
  ```

  The first call after a deploy, or after the instance has gone idle, is the cold start; call again at once for warm numbers.

## Settings and measurements

Measured on dev (`crewpoint-dev`, us-central1) on Dec 8, 2026, calling the deployed function with an identity token. "Peak memory" is the whole container (Node, Chromium and the Chromium files unpacked into `/tmp`, which Cloud Run keeps in memory), the highest of `memory.current` read every 25 ms.

| Memory setting | Run | Browser start | Receipt (English) | Receipt (Gujarati) | Report | Whole call | Peak memory |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2 GiB | Cold | 7.3 s | 0.90 s | 0.66 s | 0.75 s | 10.4 s (10.6 s at the caller) | 624 MiB |
| 2 GiB | Warm | | 0.70 s | 0.60 s | 0.64 s | 2.5 s | 632 MiB |
| 2 GiB | Warm | | 0.52 s | 0.49 s | 0.60 s | 2.1 s | 631 MiB |
| 1 GiB | Cold | 5.1 s | 0.81 s | 0.58 s | 0.66 s | 7.9 s (8.1 s at the caller) | 622 MiB |
| 1 GiB | Warm | | 0.49 s | 0.49 s | 0.78 s | 2.3 s | 629 MiB |
| 1 GiB | Warm | | 0.46 s | 0.57 s | 0.61 s | 2.1 s | 637 MiB |
| 1 GiB, 60 s | Cold | 6.6 s | 0.59 s | 0.38 s | 0.45 s | 8.7 s | 635 MiB |

Node's own memory stayed near 185 MiB; Chromium and its unpacked files make up the rest. A warm render takes about half a second a document, including the upload to Storage.

| Setting | Value | Why |
| --- | --- | --- |
| Memory | 1 GiB | Peak 637 MiB, so a third spare; 2 GiB bought no speed. Revisit if a multi-page report (#337) goes past about 800 MiB. |
| CPU | 1 | A whole CPU for Chromium; the default at 1 GiB is a fraction of one. |
| Timeout | 60 s | The slowest cold call took 10.6 s. |
| Concurrency | 1 | One render at a time per instance; Chromium needs the memory to itself. |
| Instances | at most 1 | A prototype; receipts and reports set their own. |
| Region | us-central1 | The default, as for every other function. |

The cold start is almost all Chromium unpacking itself (5 to 7 s); the container itself started in about 0.2 s. Receipts are sent after payment by a background trigger, so a cold start delays an email by seconds and no one waits on a screen. If report downloads (#337) feel slow, `minInstances: 1` keeps one warm at the cost of an idle instance.

For comparison, on a MacBook with the installed Chrome: browser start and first render about 1.8 s, then about 0.2 to 0.3 s per document; each PDF is 23 to 38 KB and one page.

## Tests

`functions/test/pdf/` renders the samples with the machine's own Chrome (`PDF_TEST_CHROME`, else the usual install paths; GitHub's Ubuntu runners have `/usr/bin/google-chrome`, run with `--no-sandbox`) and checks each PDF starts `%PDF-`, has at least one page, and that the Gujarati receipt embeds Noto Sans Gujarati and Inter. `pdfPrototype.test.ts` runs the prototype against the Storage emulator. With no Chrome the rendering tests are skipped and say so. Whether conjuncts shape correctly is checked by eye: ક્ષ (in શિક્ષણ and ક્ષત્રિય), શ્ર (in શ્રી and શ્રોફ) and દેરોદ. The owner checked the Gujarati receipt made on dev on their phone on Dec 8, 2026 and found it correct.

## If it fails

If Gujarati did not shape, or the memory or time did not fit, the receipt (#332) and report (#337) work would wait. The alternatives, in order: a larger memory setting (4 GiB with 2 CPUs); Cloud Run with a container image holding a full Chrome; or shaping with HarfBuzz (`harfbuzzjs`) and drawing glyphs into the PDF ourselves.
