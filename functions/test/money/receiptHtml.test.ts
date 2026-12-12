/**
 * Spec #321 Req 37-40; L14, L22, L41; Testing Strategy 1, 3 (#332): receipt
 * numbers, and the receipt HTML for English and Gujarati fixtures holding
 * every required line, fee and donation apart, the 501(c)(3) wording (kept
 * in English on a Gujarati receipt) and the same amounts in both. Pure; the
 * shaping check on a phone is manual.
 */
import {receiptNumber} from '../../src/money/record';
import {ReceiptView, formatAmount, receiptHtml, refundPolicyText} from '../../src/money/receiptHtml';

const JAN_15 = Date.UTC(2027, 0, 15, 18);

const view = (over: Partial<ReceiptView> = {}): ReceiptView => ({
  language: 'en', kind: 'payment', number: 'DGC-2027-0042', issuedAt: JAN_15, timeZone: 'America/Chicago',
  currency: 'USD', eventTitle: 'Convention 2027', words: {fee: 'Fee', group: 'Group'},
  organization: {legalName: 'Sample Samaj Inc.', address: '1 Main St\nChicago, IL', ein: '12-3456789', charity501c3: true},
  groupName: 'Patel', contactName: 'Asha Patel', method: 'check', reference: '1043',
  amount: 40000, feePart: 30000, donationPart: 10000,
  fee: {
    lines: [
      {name: 'Asha Patel', ageBand: 'Adult', amount: 15000},
      {name: 'Amit Patel', ageBand: 'Adult', amount: 15000},
      {name: 'Riya Patel', ageBand: 'Child', amount: 0},
    ],
    addOns: [], groupPrice: 0, capApplied: 0, adjustments: [], total: 30000,
  },
  noFee: false, paid: 30000, refunded: 0, balanceDue: 0, donationReceived: 10000,
  refundPolicy: {steps: [{until: Date.UTC(2027, 5, 1, 12), percent: 100}], afterPercent: 0},
  ...over,
});

/** The document's visible text, tags dropped and entities read back. */
const text = (html: string) => html.replace(/<style>[\s\S]*?<\/style>/, '').replace(/<[^>]+>/g, ' ')
  .replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&').replace(/&#39;/g, '\'').replace(/&quot;/g, '"').replace(/\s+/g, ' ');

describe('receiptNumber', () => {
  test('the prefix, a hyphen and four digits; digits alone without a prefix', () => {
    expect(receiptNumber('DGC-2027', 42)).toBe('DGC-2027-0042');
    expect(receiptNumber('DGC-2027-', 42)).toBe('DGC-2027-0042');
    expect(receiptNumber('', 7)).toBe('0007');
    expect(receiptNumber('R', 12345)).toBe('R-12345');
  });
});

describe('an English receipt', () => {
  const page = text(receiptHtml(view()));

  test('holds every required line (Req 38)', () => {
    for (const line of [
      'Receipt', 'Convention 2027', 'Sample Samaj Inc.', '1 Main St', 'EIN 12-3456789',
      'Receipt number DGC-2027-0042', 'Date January 15, 2027', 'Group Patel', 'Contact Asha Patel',
      'Payment method Check #1043', 'Asha Patel (Adult) $150.00', 'Riya Patel (Child) $0.00', 'Fee total $300.00',
      'Total paid $400.00', 'Paid toward the Fee so far $300.00', 'Balance due $0.00',
      'Refunds: 100% until June 1, 2027, 0% after that',
    ]) expect(page).toContain(line);
  });

  test('fee and donation are separate lines with the 501(c)(3) wording (Req 39; L41)', () => {
    expect(page).toContain('Fee Registration fee: not tax-deductible. $300.00');
    expect(page).toContain('Donation No goods or services were provided in exchange for this donation of ' +
      '$100.00. Sample Samaj Inc. is a tax-exempt organization under section 501(c)(3) of the Internal Revenue ' +
      'Code, EIN 12-3456789. Date received: January 15, 2027. $100.00');
  });

  test('without 501(c)(3) the lines stay apart but carry no tax wording', () => {
    const plain = text(receiptHtml(view({organization: {legalName: 'Club', address: '', ein: '', charity501c3: false}})));
    expect(plain).toContain('Fee $300.00');
    expect(plain).toContain('Donation $100.00');
    expect(plain).not.toContain('501(c)(3)');
    expect(plain).not.toContain('not tax-deductible');
    expect(plain).not.toContain('EIN');
  });

  test('a card payment shows its reference; Zelle names the sender', () => {
    expect(text(receiptHtml(view({method: 'card', reference: 'pi_123'})))).toContain('Payment method Card Reference pi_123');
    expect(text(receiptHtml(view({method: 'zelle', reference: 'Amit'})))).toContain('Payment method Zelle from Amit');
    expect(text(receiptHtml(view({method: 'cash', reference: null})))).toContain('Payment method Cash');
  });

  test('a refund receipt is titled so and carries no donation statement', () => {
    const refund = text(receiptHtml(view({kind: 'refund', amount: 5000, feePart: 5000, donationPart: 0,
      method: 'card', refunded: 5000})));
    expect(refund).toContain('Refund receipt');
    expect(refund).toContain('Total refunded $50.00');
    expect(refund).toContain('Refunded so far $50.00');
    expect(refund).not.toContain('No goods or services');
  });

  test('the event\'s own words and an escaped name', () => {
    const page = text(receiptHtml(view({words: {fee: 'Entry fee', group: 'Team'}, groupName: '<Patel & Co>'})));
    expect(page).toContain('Team <Patel & Co>');
    expect(page).toContain('Entry fee total $300.00');
    expect(receiptHtml(view({groupName: '<b>'}))).not.toContain('<b>');
  });
});

describe('a Gujarati receipt (Req 40)', () => {
  const page = text(receiptHtml(view({language: 'gu', words: {fee: 'ફી', group: 'જૂથ'},
    eventTitle: 'દેરોદ સંમેલન 2027'})));

  test('is in Gujarati with the same amounts and numbers', () => {
    for (const line of ['રસીદ', 'દેરોદ સંમેલન 2027', 'રસીદ નંબર DGC-2027-0042', 'ચુકવણીની રીત ચેક #1043',
      'Asha Patel (Adult) $150.00', 'કુલ ફી $300.00', 'કુલ ચૂકવેલ $400.00', 'બાકી રકમ $0.00', '15 જાન્યુઆરી, 2027']) {
      expect(page).toContain(line);
    }
    expect(page).not.toMatch(/[૦-૯]/);
  });

  test('keeps the English tax wording beside the Gujarati (L41)', () => {
    expect(page).toContain('Registration fee: not tax-deductible. નોંધણી ફી: કરમાં બાદ મળવાપાત્ર નથી.');
    expect(page).toContain('section 501(c)(3) of the Internal Revenue Code, EIN 12-3456789. Date received: January 15, 2027.');
    expect(page).toContain('$100.00ના આ દાનના બદલામાં કોઈ માલ કે સેવા આપવામાં આવી નથી.');
  });

  test('the refund policy in Gujarati', () => {
    expect(refundPolicyText(view({language: 'gu'}))).toBe('રિફંડ: 1 જૂન, 2027 સુધી 100%, પછી 0%');
  });
});

test('amounts are written in US English for every currency', () => {
  expect(formatAmount(123456, 'USD')).toBe('$1,234.56');
  expect(formatAmount(500, 'CAD')).toBe('CA$5.00');
});

/*
 * Rendered by a real Chrome where one is installed (see
 * test/pdf/renderPdf.test.ts): one Letter page with Gujarati embedded. Set
 * RECEIPT_PDF_OUT to a folder to keep the PDFs for the phone check.
 */
import {writeFileSync} from 'fs';
import {join} from 'path';
import {closePdfBrowser, renderPdf} from '../../src/pdf/renderPdf';
import {pdfFontNames, pdfPageCount} from '../../src/pdf/pdfInspect';
import {localChrome} from '../pdf/chrome';

const chrome = localChrome();
(chrome ? describe : describe.skip)('a rendered receipt', () => {
  afterAll(() => closePdfBrowser());

  test.each(['en', 'gu'] as const)('%s fits one page with its fonts embedded', async (language) => {
    const html = receiptHtml(view({language, eventTitle: language === 'gu' ? 'દેરોદ શ્રી ક્ષેત્ર સંમેલન' : 'Convention',
      ...(language === 'gu' ? {words: {fee: 'ફી', group: 'જૂથ'}} : {})}));
    const pdf = await renderPdf(html, {executablePath: chrome, args: ['--no-sandbox']});
    if (process.env.RECEIPT_PDF_OUT) writeFileSync(join(process.env.RECEIPT_PDF_OUT, `receipt-${language}.pdf`), pdf);
    expect(pdfPageCount(pdf)).toBe(1);
    const fonts = pdfFontNames(pdf);
    expect(fonts.some((f) => f.includes('Inter'))).toBe(true);
    if (language === 'gu') expect(fonts.some((f) => f.includes('NotoSansGujarati'))).toBe(true);
    if (process.env.RECEIPT_PDF_OUT) writeFileSync(join(process.env.RECEIPT_PDF_OUT, `receipt-${language}.pdf`), pdf);
  }, 60000);
});
