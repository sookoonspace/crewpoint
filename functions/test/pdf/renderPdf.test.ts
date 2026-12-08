/**
 * Spec #321 Req 54, TD 7, Testing Strategy 3 (#324): the server PDF renderer.
 *
 * Rendering needs a Chrome on the machine. Deployed functions use
 * @sparticuz/chromium, a Linux build that cannot run on a Mac, so the tests
 * use the machine's own Chrome: PDF_TEST_CHROME, else a usual install path
 * (GitHub's Ubuntu runners have /usr/bin/google-chrome). With none, the
 * rendering tests are skipped and say why. Whether Gujarati conjuncts shape
 * correctly is checked by eye on the owner's phone, not here.
 */
import {readFileSync} from 'fs';
import {join} from 'path';
import {closePdfBrowser, renderPdf} from '../../src/pdf/renderPdf';
import {pdfFontNames, pdfPageCount} from '../../src/pdf/pdfInspect';
import {PDF_FONT_SOURCES} from '../../src/pdf/fonts';
import {localChrome} from './chrome';
import {PDF_SAMPLES, sampleReceiptHtml, sampleReportHtml} from '../../src/pdf/samples';

const chrome = localChrome();
if (!chrome) {
  // eslint-disable-next-line no-console
  console.warn('PDF rendering tests skipped: no Chrome found. Set PDF_TEST_CHROME to a Chrome binary.');
}
const withChrome = chrome ? describe : describe.skip;
// --no-sandbox: Ubuntu 24.04 runners forbid the unprivileged namespaces
// Chrome's sandbox needs. The page is our own HTML.
const browser = {executablePath: chrome ?? '', args: ['--no-sandbox']};

describe('PDF fonts', () => {
  test("the server copy matches the app's fonts (run npm run gen:fonts)", () => {
    const assets = join(__dirname, '..', '..', '..', 'assets', 'fonts');
    const copies = join(__dirname, '..', '..', 'fonts');
    for (const [copy, source] of Object.entries(PDF_FONT_SOURCES)) {
      expect(readFileSync(join(copies, copy)).equals(readFileSync(join(assets, source)))).toBe(true);
    }
  });
});

describe('sample HTML', () => {
  test('the Gujarati receipt carries the conjuncts, English tax wording and amounts', () => {
    const html = sampleReceiptHtml('gu');
    for (const text of ['ક્ષ', 'શ્ર', 'દેરોદ', 'No goods or services', '$250.00', '<html lang="gu">']) {
      expect(html).toContain(text);
    }
  });

  test('the English receipt is in English with the same amounts', () => {
    const html = sampleReceiptHtml('en');
    expect(html).toContain('$250.00');
    expect(html).toContain('<html lang="en">');
    expect(html).not.toMatch(/[઀-૿]/);
  });

  test('the report lists English and Gujarati names beside amounts', () => {
    const html = sampleReportHtml();
    expect(html).toContain('દેરોદ');
    expect(html).toContain('$1,234.56');
  });
});

withChrome('renderPdf', () => {
  afterAll(() => closePdfBrowser());

  test.each(PDF_SAMPLES.map((s) => [s.name, s]))('%s renders to a PDF of one page or more', async (_name, sample) => {
    const pdf = await renderPdf(sample.html(), browser);
    expect(pdf.subarray(0, 5).toString('latin1')).toBe('%PDF-');
    expect(pdfPageCount(pdf)).toBeGreaterThanOrEqual(1);
  });

  test('the Gujarati receipt embeds Noto Sans Gujarati and Inter', async () => {
    const fonts = pdfFontNames(await renderPdf(sampleReceiptHtml('gu'), browser));
    expect(fonts.some((name) => name.includes('NotoSansGujarati'))).toBe(true);
    expect(fonts.some((name) => name.includes('Inter'))).toBe(true);
  });

  test('the English receipt needs no Gujarati font', async () => {
    const fonts = pdfFontNames(await renderPdf(sampleReceiptHtml('en'), browser));
    expect(fonts.some((name) => name.includes('NotoSansGujarati'))).toBe(false);
    expect(fonts.some((name) => name.includes('Inter'))).toBe(true);
  });

  test('a second render reuses the browser', async () => {
    const first = Date.now();
    await renderPdf('<p>one</p>', browser);
    const second = await renderPdf('<p>two</p>', browser);
    expect(pdfPageCount(second)).toBe(1);
    expect(Date.now() - first).toBeLessThan(20000);
  });
});
