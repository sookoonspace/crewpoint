import {readFileSync} from "fs";
import {join} from "path";

/**
 * The fonts server PDFs embed (Spec #321 Req 54, TD 7), as copied into
 * `functions/fonts/` by `npm run gen:fonts`: each copy's name and its source
 * under the app's `assets/fonts/`. The PDF never relies on a system font, so
 * Gujarati shapes the same on every machine that renders it.
 */
export const PDF_FONT_SOURCES: Readonly<Record<string, string>> = {
  "NotoSansGujarati-Regular.ttf": "gujarati/NotoSansGujarati-Regular.ttf",
  "NotoSansGujarati-Bold.ttf": "gujarati/NotoSansGujarati-Bold.ttf",
  "OFL-NotoSansGujarati.txt": "gujarati/OFL.txt",
  "Inter-Regular.ttf": "Inter-Regular.ttf",
  "Inter-Bold.ttf": "Inter-Bold.ttf",
  "OFL-Inter.txt": "OFL.txt",
};

/** Where the copies live, from `src/pdf/` and `lib/pdf/` alike. */
export const PDF_FONT_DIR = join(__dirname, "..", "..", "fonts");

/**
 * The CSS font stack for PDF templates: Inter for Latin letters and digits,
 * Noto Sans Gujarati for everything Inter lacks.
 */
export const PDF_FONT_STACK = "\"CP Inter\", \"CP Noto Sans Gujarati\"";

const FACES: ReadonlyArray<{name: string; file: string; weight: number}> = [
  {name: "CP Inter", file: "Inter-Regular.ttf", weight: 400},
  {name: "CP Inter", file: "Inter-Bold.ttf", weight: 700},
  {name: "CP Noto Sans Gujarati", file: "NotoSansGujarati-Regular.ttf", weight: 400},
  {name: "CP Noto Sans Gujarati", file: "NotoSansGujarati-Bold.ttf", weight: 700},
];

let css: string | undefined;

/**
 * `@font-face` rules carrying the bundled fonts as data URLs, so a page set
 * with `setContent` needs no file or network access to load them.
 */
export function pdfFontCss(): string {
  if (css === undefined) {
    css = FACES.map(({name, file, weight}) => {
      const data = readFileSync(join(PDF_FONT_DIR, file)).toString("base64");
      return `@font-face{font-family:"${name}";font-weight:${weight};font-style:normal;` +
        `src:url(data:font/ttf;base64,${data}) format("truetype");}`;
    }).join("\n");
  }
  return css;
}
