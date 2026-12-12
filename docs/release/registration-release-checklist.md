# Registration (Stage 2A) release checklist

Spec #233 Requirement 59b: every line below must be done before Stage 2A is
released. "Released" means turned on for real families: the convention's
registration opens in February 2027, on prod. Until then the work lives on
`crewpoint-dev`; stg and prod are untouched.

Mark each line ✅ with the date and who checked it, or ❌ with what failed.
A miss goes to the owner, who decides the remedy; nothing is accepted
silently.

## 1. Gujarati reviewed by a native speaker

The owner signs off the Gujarati from the generated review sheet,
`docs/i18n/gujarati-review.pdf` (regenerate with
`python3 scripts/gujarati_review_pdf.py` after any change). It lists every
Gujarati string beside its English: the approved spelling list, the app's
screen text, every email, and the event words (defaults and each
template's). Nothing in Gujarati shipped before this release, so the sheet
covers all of it.

| Step | Result | Date | Notes |
| --- | --- | --- | --- |
| Sheet generated from `main` | ✅ | Dec 12, 2026 | 1,330 items: 63 key words (Fee ફી replacing Charge), screen text including Fees and payments, the fee on the form, Finance's money tools, the Payments section, donations, Download receipt, cancelling and refunds, the age band change prompt and the Stripe connection, the emails (now with the receipt, refund request and event cancelled emails), 56 event words, and a new Part 5 with the words on receipt PDFs; first made Dec 6 with 870 |
| Every line marked OK or corrected by the reviewer | Not yet | | |
| Corrections made in the ARB, email templates, label defaults and templates | Not yet | | |
| Corrected spellings added to `docs/i18n/gujarati_terms.json` (with the wrong spelling under `wrong`), `"reviewed": true` | Not yet | | |
| Sheet regenerated after the corrections and checked once more | Not yet | | |
| Owner's sign-off | Not yet | | |

## 2. Spelling checks in CI

| Check | Result | Date | Notes |
| --- | --- | --- | --- |
| English strings pass cspell (`npx --yes cspell@8.19.4 --no-progress`, run by `flutter.yml`) | ✅ | Dec 6, 2026 | Green on `main` |
| Approved Gujarati spellings (`test/i18n/gujarati_spelling_test.dart`), A-03's દેરોદ | ✅ | Dec 6, 2026 | Green on `main`; rerun after the review's corrections |

## 3. Manual checks (Spec #233 Testing Strategy 7)

### Email delivery from the sending domain (O-04)

Sending domain `crewpoint.sookoon.space` (Resend; domain verified Nov 24,
2026; confirm SPF, DKIM and DMARC are all published before the inbox
checks). Steps in `docs/ops/email.md`, "Turning
on real delivery". Outside prod only `serverConfig/mail.allowedRecipients`
is emailed, so add each test inbox there first.

| Check | Result | Date | Notes |
| --- | --- | --- | --- |
| `deliveryCheck` arrives in a Gmail inbox, not spam | ✅ | Nov 25, 2026 | derodian@gmail.com, `sent` by Resend |
| Arrives in an Outlook (outlook.com or hotmail.com) inbox, not spam | Skipped | Dec 7, 2026 | The owner chose to skip it: no Outlook account |
| Arrives in a Yahoo inbox, not spam | ✅ | Dec 7, 2026 | `deliveryCheck` in English and Gujarati, both in the inbox |
| A Gujarati email (a registration confirmation for an account set to Gujarati) shows Gujarati correctly in each of the three | ✅ Gmail, Yahoo | Dec 7, 2026 | The Gujarati `deliveryCheck` read correctly in both; Outlook skipped |
| Prod's sending domain and `serverConfig/mail` set up before launch | Not yet | | Prod is untouched until the owner says so |

### Sign-in codes by text message

| Check | Result | Date | Notes |
| --- | --- | --- | --- |
| A code reaches a US number | ✅ | Nov 25, 2026 | |
| A code reaches a Canadian number | Not yet | | Needs a Canadian number |
| A code reaches a UK number | Not yet | | Needs a UK number |
| Firebase's SMS region policy refuses other countries | Not yet | | The app refuses them first (tested); the console policy itself is not exercised. `docs/ops/sign-in.md` |

### Email sign-in links on phones (details in `docs/ops/sign-in.md`)

| Check | Result | Date | Notes |
| --- | --- | --- | --- |
| iPhone, app installed: the link opens the app and signs in | Not yet | | The Mac's Xcode 26.3 can't install on iOS 27.2.1; update macOS and Xcode first |
| iPhone, no app (Safari): signs in on the web | Not yet | | |
| Android, app installed | ✅ (emulator) | Nov 25, 2026 | Repeat on a real Android phone |
| Android, no app (Chrome) | ✅ (emulator) | Nov 25, 2026 | Repeat on a real Android phone |
| A second device asks for the email, and refuses a different one | ✅ | Nov 25, 2026 | |
| An expired or used link offers a new link, a phone code, Google and Apple | ✅ | Nov 25, 2026 | |
| One account per email address (Google, then an email link) on dev, stg and prod | ✅ dev | Nov 25, 2026 | Also automated on the Auth emulator (L-06); check the console setting on stg and prod before launch |

### Speed (Spec #233 Requirement 69)

The event page shows its content within 4 seconds and the form is usable
within 6, under the conditions in `docs/testing/load-baselines.md` (Fast 4G,
4x CPU, empty cache, median of 5, then a real mid-range Android phone on
mobile data).

| Check | Result | Date | Notes |
| --- | --- | --- | --- |
| Content within 4 s | ✅ | Dec 6, 2026 | Median 0.29 s (server-rendered first page) |
| Usable within 6 s | ❌ | Dec 6, 2026 | App ready at a median 8.6 s (13.4 s on Nov 25), 4.06 MB downloaded; the owner decides the remedy |
| A real mid-range Android phone on mobile data | ❌ | Nov 25, 2026 | Blank after the first page; re-check on the owner's phone |

### Savita's unaided web registration in Gujarati (U-05)

| Check | Result | Date | Notes |
| --- | --- | --- | --- |
| A Gujarati-speaking older family member registers on the web in Gujarati with no help: event page, sign-in, form, waiver, review, result, my registration | Not yet | | Watch without helping; note every place they hesitate |

## 4. Automated suites

| Check | Result | Date | Notes |
| --- | --- | --- | --- |
| Acceptance: every finished scenario green (`acceptance.yml`) | ✅ | Dec 6, 2026 | 89 finished scenarios; the 7 red tests are planned Stage 3 gaps |
| `flutter.yml` and `functions.yml` green on `main` | ✅ | Dec 6, 2026 | |
| Report regenerated (`docs/testing/CONVENTION_TEST_REPORT_v4.md`) | ✅ | Dec 6, 2026 | |

## Sign-off

| | Name | Date |
| --- | --- | --- |
| Gujarati reviewed | | |
| Manual checks complete | | |
| Owner approves the release | | |
