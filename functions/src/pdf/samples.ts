import {PDF_FONT_STACK, pdfFontCss} from "./fonts";

/**
 * Sample documents for the PDF prototype (Spec #321 Req 54, #324): an English
 * and a Gujarati receipt and a one-page finance report. The Gujarati text
 * carries the conjuncts the owner checks on their phone (ક્ષ in શિક્ષણ, શ્ર in
 * શ્રી) and દેરોદ, beside English tax wording and amounts. Nothing here is
 * real data; the receipt (#332) and report (#337) templates replace them.
 */
export type SampleLanguage = "en" | "gu";

function page(language: SampleLanguage | "en-gu", title: string, body: string): string {
  const lang = language === "en" ? "en" : "gu";
  return `<!doctype html>
<html lang="${lang}">
<head>
<meta charset="utf-8">
<title>${title}</title>
<style>
${pdfFontCss()}
@page { size: Letter; margin: 18mm 16mm; }
* { box-sizing: border-box; }
body { font-family: ${PDF_FONT_STACK}; font-size: 11pt; line-height: 1.45; color: #1a1a1a; margin: 0; }
h1 { font-size: 20pt; margin: 0 0 2mm; }
.gap { height: 6mm; }
.muted { color: #555; }
.head { display: flex; justify-content: space-between; align-items: flex-start;
  border-bottom: 2px solid #1f6f5c; padding-bottom: 4mm; margin-bottom: 5mm; }
table { width: 100%; border-collapse: collapse; }
th, td { text-align: left; padding: 2mm 1.5mm; border-bottom: 1px solid #ddd; vertical-align: top; }
th { font-weight: 700; background: #eef5f3; }
td.amount, th.amount { text-align: right; font-variant-numeric: tabular-nums; white-space: nowrap; }
tr.total td { font-weight: 700; border-top: 2px solid #1a1a1a; border-bottom: none; }
.note { margin-top: 6mm; padding: 3mm; background: #f6f6f6; font-size: 9.5pt; }
</style>
</head>
<body>
${body}
</body>
</html>`;
}

const RECEIPT_NUMBER = "DGC-2027-0042";
const TAX_WORDING = "No goods or services were provided in exchange for the donation. " +
  "CrewPoint Sample Nonprofit is a 501(c)(3) organization, EIN 00-0000000.";

interface ReceiptWords {
  title: string;
  event: string;
  number: string;
  date: string;
  dateValue: string;
  receivedFrom: string;
  payer: string;
  place: string;
  method: string;
  methodValue: string;
  item: string;
  amount: string;
  fee: string;
  donation: string;
  total: string;
  thanks: string;
}

const RECEIPT_WORDS: Record<SampleLanguage, ReceiptWords> = {
  en: {
    title: "Receipt",
    event: "Sample Convention 2027",
    number: "Receipt number",
    date: "Date",
    dateValue: "January 15, 2027",
    receivedFrom: "Received from",
    payer: "Amit Patel",
    place: "Place",
    method: "Payment method",
    methodValue: "Card ending 4242",
    item: "Item",
    amount: "Amount",
    fee: "Registration fee (3 people)",
    donation: "Donation to the education fund",
    total: "Total",
    thanks: "Thank you. This is a sample receipt.",
  },
  gu: {
    title: "રસીદ",
    event: "નમૂના સંમેલન 2027",
    number: "રસીદ નંબર",
    date: "તારીખ",
    dateValue: "15 જાન્યુઆરી 2027",
    receivedFrom: "આમના તરફથી મળ્યા",
    payer: "શ્રી અમિત પટેલ",
    place: "ગામ",
    method: "ચુકવણીની રીત",
    methodValue: "કાર્ડ, છેલ્લા અંક 4242",
    item: "વિગત",
    amount: "રકમ",
    fee: "નોંધણી ફી (3 વ્યક્તિ)",
    donation: "શિક્ષણ ફંડમાં દાન",
    total: "કુલ",
    thanks: "આભાર. આ નમૂના રસીદ છે.",
  },
};

/** A sample receipt: a fee and a donation shown apart, with a total. */
export function sampleReceiptHtml(language: SampleLanguage): string {
  const w = RECEIPT_WORDS[language];
  const place = language === "gu" ? "દેરોદ" : "Sample Village";
  return page(language, `${w.title} ${RECEIPT_NUMBER}`, `
<div class="head">
  <div><h1>${w.title}</h1><div class="muted">${w.event}</div></div>
  <div class="muted">CrewPoint Sample Nonprofit</div>
</div>
<table>
  <tr><th>${w.number}</th><td>${RECEIPT_NUMBER}</td></tr>
  <tr><th>${w.date}</th><td>${w.dateValue}</td></tr>
  <tr><th>${w.receivedFrom}</th><td>${w.payer}</td></tr>
  <tr><th>${w.place}</th><td>${place}</td></tr>
  <tr><th>${w.method}</th><td>${w.methodValue}</td></tr>
</table>
<div class="gap"></div>
<table>
  <tr><th>${w.item}</th><th class="amount">${w.amount}</th></tr>
  <tr><td>${w.fee}</td><td class="amount">$150.00</td></tr>
  <tr><td>${w.donation}</td><td class="amount">$100.00</td></tr>
  <tr class="total"><td>${w.total}</td><td class="amount">$250.00</td></tr>
</table>
<div class="note">${TAX_WORDING}</div>
<p>${w.thanks}</p>`);
}

const REPORT_ROWS: ReadonlyArray<[string, string, string, number, number]> = [
  ["Patel", "પટેલ", "Paid", 25000, 25000],
  ["Kshatriya", "ક્ષત્રિય", "Part paid", 40000, 20000],
  ["Shroff", "શ્રોફ", "Paid", 15000, 15000],
  ["Desai", "દેસાઈ (દેરોદ)", "Not paid", 30000, 0],
  ["Shah", "શાહ", "Paid", 13456, 13456],
];

function dollars(cents: number): string {
  return "$" + (cents / 100).toLocaleString("en-US", {minimumFractionDigits: 2, maximumFractionDigits: 2});
}

/** A sample one-page finance report: each group's fees, paid and owed. */
export function sampleReportHtml(): string {
  const billed = REPORT_ROWS.reduce((sum, row) => sum + row[3], 0);
  const paid = REPORT_ROWS.reduce((sum, row) => sum + row[4], 0);
  const rows = REPORT_ROWS.map(([en, gu, status, fee, done]) =>
    `<tr><td>${en}<br><span class="muted">${gu}</span></td><td>${status}</td>` +
    `<td class="amount">${dollars(fee)}</td><td class="amount">${dollars(done)}</td>` +
    `<td class="amount">${dollars(fee - done)}</td></tr>`).join("\n");
  return page("en-gu", "Finance report", `
<div class="head">
  <div><h1>Finance report</h1><div class="muted">નાણાકીય અહેવાલ · Sample Convention 2027</div></div>
  <div class="muted">January 15, 2027</div>
</div>
<table>
  <tr><th>Group</th><th>Status</th><th class="amount">Fees</th><th class="amount">Paid</th><th class="amount">Owed</th></tr>
${rows}
  <tr class="total"><td>Total</td><td></td><td class="amount">${dollars(billed)}</td>` +
    `<td class="amount">${dollars(paid)}</td><td class="amount">${dollars(billed - paid)}</td></tr>
</table>
<div class="note">Sample report for the PDF prototype. Amounts are in US dollars.</div>`);
}

/** The prototype's documents, by the name each is saved under. */
export const PDF_SAMPLES: ReadonlyArray<{name: string; html: () => string}> = [
  {name: "receipt-en", html: () => sampleReceiptHtml("en")},
  {name: "receipt-gu", html: () => sampleReceiptHtml("gu")},
  {name: "report", html: sampleReportHtml},
];
