import type {Browser, PuppeteerNode} from "puppeteer-core";
import type Chromium from "@sparticuz/chromium";

/**
 * puppeteer-core and @sparticuz/chromium are ES modules only. Node 22 loads
 * them with require. Node's own require is taken from the built-in module
 * directly, so Jest's CommonJS runtime, which cannot load them, never tries.
 */
const nodeRequire = (process.getBuiltinModule("module") as typeof import("module"))
  .createRequire(__filename);

/**
 * Server-side PDFs (Spec #321 Req 54, TD 7): HTML in, PDF bytes out, printed
 * by headless Chromium so complex scripts such as Gujarati shape correctly
 * (the app's Dart PDF library cannot, issue #29).
 *
 * Templates carry their own fonts (`pdfFontCss`), so nothing depends on the
 * fonts installed where it runs. One browser is kept per instance and reused
 * by later renders; each render gets its own page.
 */
export interface PdfBrowserOptions {
  /** A Chrome to run. Without it, @sparticuz/chromium's Linux build is used. */
  executablePath?: string;
  /** Extra Chrome flags (tests pass `--no-sandbox`). */
  args?: string[];
}

export interface RenderPdfOptions extends PdfBrowserOptions {
  /** Paper size; Letter by default (US events). */
  format?: "Letter" | "A4";
}

let browser: Promise<Browser> | undefined;
let launches = 0;

/** How many times this instance has started a browser (cold starts). */
export function pdfBrowserLaunches(): number {
  return launches;
}

async function serverlessChromium(): Promise<{executablePath: string; args: string[]}> {
  // Loaded only where no Chrome is given, so tests never unpack it.
  const chromium = (nodeRequire("@sparticuz/chromium") as {default: typeof Chromium}).default;
  return {executablePath: await chromium.executablePath(), args: chromium.args};
}

async function launch(options: PdfBrowserOptions): Promise<Browser> {
  launches++;
  const base = options.executablePath ?
    {executablePath: options.executablePath, args: [] as string[]} :
    await serverlessChromium();
  const puppeteer = (nodeRequire("puppeteer-core") as {default: PuppeteerNode}).default;
  return puppeteer.launch({
    executablePath: base.executablePath,
    args: [...base.args, ...(options.args ?? [])],
    headless: true,
  });
}

/** The instance's browser, started on first use or after it went away. */
export async function pdfBrowser(options: PdfBrowserOptions = {}): Promise<Browser> {
  if (browser) {
    const current = await browser.catch(() => undefined);
    if (current?.connected) return current;
  }
  browser = launch(options);
  browser.catch(() => {
    browser = undefined;
  });
  return browser;
}

/** Renders a whole HTML document to PDF bytes. */
export async function renderPdf(html: string, options: RenderPdfOptions = {}): Promise<Buffer> {
  const page = await (await pdfBrowser(options)).newPage();
  try {
    await page.setContent(html, {waitUntil: "load"});
    await page.evaluate(() => document.fonts.ready.then(() => undefined));
    const pdf = await page.pdf({
      format: options.format ?? "Letter",
      printBackground: true,
      preferCSSPageSize: true,
    });
    return Buffer.from(pdf);
  } finally {
    await page.close().catch(() => undefined);
  }
}

/** Closes the instance's browser, if any. */
export async function closePdfBrowser(): Promise<void> {
  const current = browser;
  browser = undefined;
  const open = await current?.catch(() => undefined);
  await open?.close();
}
