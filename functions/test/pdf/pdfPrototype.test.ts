/**
 * Spec #321 Req 54 (#324): the prototype renders the samples and saves them
 * to Storage under pdfPrototype/, here the Storage emulator. Needs a Chrome
 * on the machine (see renderPdf.test.ts); skipped without one.
 */
import {getStorage} from 'firebase-admin/storage';
import {closePdfBrowser} from '../../src/pdf/renderPdf';
import {pdfPageCount} from '../../src/pdf/pdfInspect';
import {prototypeAllowed, runPdfPrototype} from '../../src/pdf/pdfPrototype';
import {getAdminApp} from '../setup';
import {localChrome} from './chrome';

const chrome = localChrome();
const withChrome = chrome && process.env.FIREBASE_STORAGE_EMULATOR_HOST ? describe : describe.skip;

describe('prototypeAllowed', () => {
  test('runs on dev and demo projects only', () => {
    expect(prototypeAllowed('crewpoint-dev')).toBe(true);
    expect(prototypeAllowed('demo-crewpoint')).toBe(true);
    expect(prototypeAllowed('crewpoint-stg')).toBe(false);
    expect(prototypeAllowed('crewpoint-prod')).toBe(false);
    expect(prototypeAllowed(undefined)).toBe(false);
  });
});

withChrome('runPdfPrototype', () => {
  beforeAll(() => getAdminApp());
  afterAll(() => closePdfBrowser());

  test('saves each sample to pdfPrototype/ and reports the run', async () => {
    const report = await runPdfPrototype({executablePath: chrome, args: ['--no-sandbox']});

    expect(report.renders.map((r) => r.path)).toEqual([
      'pdfPrototype/receipt-en.pdf',
      'pdfPrototype/receipt-gu.pdf',
      'pdfPrototype/report.pdf',
    ]);
    const gujarati = report.renders.find((r) => r.name === 'receipt-gu')!;
    expect(gujarati.fonts.some((f) => f.includes('NotoSansGujarati'))).toBe(true);

    for (const render of report.renders) {
      const [saved] = await getStorage().bucket().file(render.path).download();
      expect(saved.length).toBe(render.bytes);
      expect(pdfPageCount(saved)).toBeGreaterThanOrEqual(1);
    }

    const again = await runPdfPrototype({executablePath: chrome, args: ['--no-sandbox']});
    expect(again.coldStart).toBe(false);
    expect(again.launchMs).toBe(0);
  });
});
