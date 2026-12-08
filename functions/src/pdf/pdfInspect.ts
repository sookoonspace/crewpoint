/**
 * Small checks on PDF bytes, enough for tests and the prototype's report:
 * Chromium writes page and font dictionaries uncompressed.
 */

/** The number of page objects in a PDF. */
export function pdfPageCount(pdf: Buffer): number {
  return pdf.toString("latin1").match(/\/Type\s*\/Page(?![a-zA-Z])/g)?.length ?? 0;
}

/** The embedded fonts' base names, without the subset prefix (`ABCDEF+`). */
export function pdfFontNames(pdf: Buffer): string[] {
  const names = new Set<string>();
  for (const match of pdf.toString("latin1").matchAll(/\/BaseFont\s*\/(?:[A-Z]{6}\+)?([^\s/<>[\]()]+)/g)) {
    names.add(match[1]);
  }
  return [...names];
}
