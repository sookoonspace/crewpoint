/**
 * Receipt HTML (Spec #321 Req 37-40; L14, L22, L41; #332), pure: a
 * [ReceiptView] in, a whole HTML document out, which `renderPdf` prints.
 *
 * Fee and donation are always separate lines. For a 501(c)(3) organizer
 * the donation line carries the legal name, EIN, date and the
 * no-goods-or-services statement, and the fee line says it is a
 * registration fee and not tax-deductible; on a Gujarati receipt that
 * wording stays in English with the Gujarati beside it. Amounts are written
 * the same way in both languages (`en-US`), and so are dates' digits.
 */
import {PDF_FONT_STACK, pdfFontCss} from "../pdf/fonts";
import words from "./receipt_words.json";

export type ReceiptLanguage = "en" | "gu";
type Words = typeof words.en;

export interface ReceiptView {
  language: ReceiptLanguage;
  kind: "payment" | "refund";
  number: string;
  /** When it was issued, in milliseconds. */
  issuedAt: number;
  timeZone: string;
  currency: string;
  eventTitle: string;
  /** The event's own words, in the receipt's language. */
  words: {fee: string; group: string};
  organization: {legalName: string; address: string; ein: string; charity501c3: boolean};
  groupName: string;
  contactName: string;
  method: string | null;
  reference: string | null;
  amount: number;
  feePart: number;
  donationPart: number;
  fee: {
    lines: {name: string; ageBand: string | null; amount: number}[];
    addOns: {session: string; name: string; amount: number}[];
    groupPrice: number;
    /** How much the cap took off. */
    capApplied: number;
    adjustments: {reason: string; amount: number}[];
    total: number;
  } | null;
  noFee: boolean;
  /** Paid toward the fee so far, after this payment or refund. */
  paid: number;
  refunded: number;
  balanceDue: number;
  donationReceived: number;
  refundPolicy: {steps: {until: number; percent: number}[]; afterPercent: number} | null;
}

const WORDS: Record<ReceiptLanguage, Words> = {en: words.en, gu: words.gu};

/** HTML-escaped text. */
export function esc(text: string): string {
  return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;").replace(/'/g, "&#39;");
}

/** [template] with each `{{name}}` filled from [values] (not escaped). */
function fill(template: string, values: Record<string, string> = {}): string {
  return template.replace(/\{\{(\w+)\}\}/g, (_, k: string) => values[k] ?? "");
}

/** An amount in cents, written as US English in every language (Req 40). */
export function formatAmount(cents: number, currency: string): string {
  return new Intl.NumberFormat("en-US", {style: "currency", currency}).format(cents / 100);
}

/** A date in the event's zone, in the language's month names with Western digits. */
export function formatDate(ms: number, timeZone: string, language: ReceiptLanguage): string {
  const locale = language === "gu" ? "gu-IN-u-nu-latn" : "en-US";
  return new Intl.DateTimeFormat(locale, {timeZone, year: "numeric", month: "long", day: "numeric"})
    .format(new Date(ms));
}

/** How it was paid, with its reference: "Check #1043", "Zelle from Amit". */
export function methodText(w: Words, method: string | null, reference: string | null): string {
  switch (method) {
  case "check": return reference ? fill(w.methodCheckNumber, {number: reference}) : w.methodCheck;
  case "zelle": return reference ? fill(w.methodZelleFrom, {name: reference}) : w.methodZelle;
  case "cash": return w.methodCash;
  case "card": return w.methodCard;
  default: return method ?? "";
  }
}

/** The refund policy in one line (Req 38), or null without one. */
export function refundPolicyText(view: ReceiptView): string | null {
  const policy = view.refundPolicy;
  if (!policy) return null;
  const w = WORDS[view.language];
  const steps = [
    ...policy.steps.map((s) => fill(w.refundStep, {
      percent: String(s.percent), date: formatDate(s.until, view.timeZone, view.language),
    })),
    fill(w.refundAfter, {percent: String(policy.afterPercent)}),
  ];
  return fill(w.refundPolicy, {steps: steps.join(", ")});
}

/** The 501(c)(3) wording, in English and, for Gujarati, Gujarati too (L41). */
function taxWording(view: ReceiptView, key: "taxDonation" | "taxFee"): string {
  const values = {
    amount: formatAmount(view.donationPart, view.currency),
    legalName: view.organization.legalName,
    ein: view.organization.ein,
    date: formatDate(view.issuedAt, view.timeZone, "en"),
  };
  const english = `<div class="tax" lang="en">${esc(fill(words.en[key], values))}</div>`;
  if (view.language === "en") return english;
  const gujarati = fill(words.gu[key], {...values, date: formatDate(view.issuedAt, view.timeZone, "gu")});
  return `${english}<div class="tax">${esc(gujarati)}</div>`;
}

const STYLE = `
@page { size: Letter; margin: 12mm 14mm; }
* { box-sizing: border-box; }
body { font-family: ${PDF_FONT_STACK}; font-size: 10pt; line-height: 1.35; color: #1a1a1a; margin: 0; }
h1 { font-size: 18pt; margin: 0 0 1mm; }
h2 { font-size: 11pt; margin: 4mm 0 1.5mm; }
.muted { color: #555; }
.head { display: flex; justify-content: space-between; align-items: flex-start; gap: 8mm;
  border-bottom: 2px solid #1f6f5c; padding-bottom: 3mm; margin-bottom: 3mm; }
.org { text-align: right; white-space: pre-line; }
table { width: 100%; border-collapse: collapse; }
th, td { text-align: left; padding: 1.1mm 1.5mm; border-bottom: 1px solid #ddd; vertical-align: top; }
th { font-weight: 700; width: 38%; background: #eef5f3; }
td.amount { text-align: right; font-variant-numeric: tabular-nums; white-space: nowrap; width: 28%; }
tr.total td { font-weight: 700; border-top: 2px solid #1a1a1a; border-bottom: none; }
.tax { font-size: 9pt; color: #333; margin-top: 1mm; }
.note { margin-top: 4mm; padding: 2.5mm; background: #f6f6f6; font-size: 9.5pt; }
`;

/** A row of a two-column table: text, then an amount. */
const amountRow = (text: string, amount: string, extra = "", cls = "") =>
  `<tr${cls ? ` class="${cls}"` : ""}><td>${esc(text)}${extra}</td><td class="amount">${esc(amount)}</td></tr>`;

/** The whole receipt document; see the module comment. */
export function receiptHtml(view: ReceiptView): string {
  const w = WORDS[view.language];
  const money = (cents: number) => formatAmount(cents, view.currency);
  const ew = {fee: view.words.fee, group: view.words.group};
  const refund = view.kind === "refund";
  const charity = view.organization.charity501c3 && !refund;
  const title = refund ? w.refundReceipt : w.receipt;
  const org = view.organization;
  const orgLines = [org.legalName, org.address, org.ein ? fill(w.ein, {ein: org.ein}) : ""].filter(Boolean);

  const facts = [
    [w.number, view.number],
    [w.date, formatDate(view.issuedAt, view.timeZone, view.language)],
    [fill(w.group, ew), view.groupName],
    ...(view.contactName ? [[w.contact, view.contactName]] : []),
    [refund ? w.refundMethod : w.method, methodText(w, view.method, view.reference)],
    ...(view.method === "card" && view.reference ? [[w.reference, view.reference]] : []),
  ].map(([k, v]) => `<tr><th>${esc(k)}</th><td>${esc(v)}</td></tr>`).join("\n");

  const parts = [
    ...(view.feePart !== 0 || view.donationPart === 0 ?
      [amountRow(fill(w.feePart, ew), money(view.feePart), charity ? taxWording(view, "taxFee") : "")] : []),
    ...(view.donationPart !== 0 ?
      [amountRow(w.donationPart, money(view.donationPart), charity ? taxWording(view, "taxDonation") : "")] : []),
    amountRow(refund ? w.totalRefunded : w.total, money(view.amount), "", "total"),
  ].join("\n");

  const fee = view.fee;
  const feeRows = fee ? [
    ...fee.lines.map((l) => amountRow(l.ageBand ? `${l.name} (${l.ageBand})` : l.name, money(l.amount))),
    ...fee.addOns.map((a) => amountRow(fill(w.addOn, {session: a.session, name: a.name}), money(a.amount))),
    ...(fee.groupPrice ? [amountRow(fill(w.groupPrice, ew), money(fee.groupPrice))] : []),
    ...(fee.capApplied ? [amountRow(fill(w.capApplied, ew), money(-fee.capApplied))] : []),
    ...fee.adjustments.map((a) => amountRow(fill(w.adjustment, {reason: a.reason}), money(a.amount))),
    ...(view.noFee ? [amountRow(fill(w.noFee, ew), money(0))] : []),
    amountRow(fill(w.feeTotal, ew), money(view.noFee ? 0 : fee.total), "", "total"),
  ].join("\n") : "";

  const summary = [
    amountRow(fill(w.paidToDate, ew), money(view.paid)),
    ...(view.refunded ? [amountRow(w.refundedToDate, money(view.refunded))] : []),
    ...(view.donationReceived ? [amountRow(w.donationReceived, money(view.donationReceived))] : []),
    amountRow(w.balanceDue, money(Math.max(0, view.balanceDue)), "", "total"),
  ].join("\n");

  const policy = refundPolicyText(view);
  return `<!doctype html>
<html lang="${view.language}">
<head>
<meta charset="utf-8">
<title>${esc(`${title} ${view.number}`)}</title>
<style>
${pdfFontCss()}
${STYLE}
</style>
</head>
<body>
<div class="head">
  <div><h1>${esc(title)}</h1><div class="muted">${esc(view.eventTitle)}</div></div>
  <div class="org muted">${orgLines.map(esc).join("\n")}</div>
</div>
<table>
${facts}
</table>
<h2>${esc(refund ? w.thisRefund : w.thisPayment)}</h2>
<table>
${parts}
</table>
${fee ? `<h2>${esc(fill(w.feeHeading, ew))}</h2>
<table>
${feeRows}
</table>` : ""}
<h2>${esc(w.summary)}</h2>
<table>
${summary}
</table>
${policy ? `<div class="note">${esc(policy)}</div>` : ""}
<p>${esc(w.thanks)}</p>
</body>
</html>`;
}
