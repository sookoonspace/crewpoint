import {existsSync} from 'fs';

/**
 * A Chrome to render test PDFs with: PDF_TEST_CHROME, else a usual install
 * path (GitHub's Ubuntu runners have /usr/bin/google-chrome). Deployed
 * functions use @sparticuz/chromium, a Linux build that cannot run on a Mac.
 */
export function localChrome(): string | undefined {
  const candidates = [
    process.env.PDF_TEST_CHROME,
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    '/usr/bin/google-chrome',
    '/usr/bin/google-chrome-stable',
    '/usr/bin/chromium',
    '/usr/bin/chromium-browser',
  ];
  return candidates.find((path): path is string => !!path && existsSync(path));
}
