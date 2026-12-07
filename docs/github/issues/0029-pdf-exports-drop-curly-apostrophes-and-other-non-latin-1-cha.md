# Issue #29: PDF exports drop curly apostrophes and other non-Latin-1 characters

- **State:** open
- **Opened:** 2026-08-13 by sookoonspace
- **Labels:** bug
- **Link:** https://github.com/sookoonspace/crewpoint/issues/29

> Copy of the GitHub issue, made by `scripts/mirror_github.py`. Edit on GitHub, then rerun the script.

## Description

## Symptom

Exporting a PDF logs, on device:

```
flutter: Helvetica has no Unicode support see https://github.com/DavBfr/dart_pdf/wiki/Fonts-Management
flutter: Helvetica-Bold has no Unicode support see https://github.com/DavBfr/dart_pdf/wiki/Fonts-Management
flutter: Unable to find a font to draw "’" (U+2019) try to provide a TextStyle.fontFallback
```

The character is **dropped from the exported PDF**. Surfaced during the Wave 2 iOS boot smoke (#18), but it is **not** a regression from that wave — `pdf` and `printing` are untouched by Waves 1 and 2.

## Cause

`expense_pdf_builder.dart:72` and `task_pdf_builder.dart` both construct `pw.Document()` with **no `theme:`**, so the `pdf` package falls back to its built-in Type 1 Helvetica. Those base-14 PDF fonts are WinAnsi-encoded and cannot represent most non-Latin-1 codepoints.

`lib/app/core/constants/app_pdf_theme.dart` defines only `PdfColor` values — there is no font configuration anywhere in the PDF path.

## Why this matters more than it looks

U+2019 is the **curly apostrophe**, which iOS and macOS keyboards produce automatically via smart punctuation. Any user typing `Sarah's birthday` on an iPhone actually stores `Sarah’s birthday`. That text flows into PDF exports through event titles, expense descriptions, task titles, and member names.

So this is not an exotic-input edge case — it is the default behaviour of the platform most of the userbase types on. The character silently disappears; there is no error surfaced to the user.

Likely also affected: curly double quotes (U+201C / U+201D), the en/em dash (U+2013 / U+2014), the ellipsis (U+2026), accented names, and any non-Latin script.

## Fix sketch

Bundle a Unicode TTF and set it as the document theme:

```dart
final theme = pw.ThemeData.withFont(
  base: await PdfGoogleFonts.<face>Regular(),   // or a bundled asset
  bold: await PdfGoogleFonts.<face>Bold(),
  italic: ...,
);
final doc = pw.Document(theme: theme);
```

Points to settle when picking this up:

- **Bundled asset vs `printing`'s `PdfGoogleFonts`** — the latter fetches at runtime, which conflicts with the offline-first pillar and would fail exactly when a user is offline. A bundled asset is the safer default; it costs app size.
- **Which face** — the app UI already uses Poppins (display) and Inter (body) via `google_fonts`. Matching the PDF to Inter would make exports look intentional rather than generic.
- The builders are deliberately Flutter-free pure Dart (`AppPdfTheme` exists precisely to keep them that way). Loading a font asset must not drag a Flutter import into them — pass the loaded font in, rather than reading the asset inside the builder.

## Verification

`test/app/features/budget/expense_pdf_builder_test.dart` and the tasks equivalent should gain a case asserting that a title containing `’` survives a round-trip. The existing suite passes today precisely because no test uses a non-Latin-1 character.

Note the "Helvetica has no Unicode support" warning is already visible in `flutter test` output from `export_journey_test.dart` — it has been there the whole time without a failing assertion.

## Related

- #18 Wave 2 — where this surfaced
- `lib/app/features/budget/data/expense_pdf_builder.dart`
- `lib/app/features/tasks/data/task_pdf_builder.dart`
- `lib/app/core/constants/app_pdf_theme.dart`
