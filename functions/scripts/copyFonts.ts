/**
 * Copies the fonts server PDFs embed (Spec #321 Req 54, TD 7) from the app's
 * `assets/fonts/` to `functions/fonts/`, which deploys with the functions:
 * Noto Sans Gujarati for Gujarati and Inter for Latin text, with their
 * licences. A test fails when the copy falls behind.
 *
 *   npm run gen:fonts
 */
import {copyFileSync, mkdirSync} from "fs";
import {join} from "path";
import {PDF_FONT_SOURCES} from "../src/pdf/fonts";

const assets = join(__dirname, "../../assets/fonts");
const to = join(__dirname, "../fonts");
mkdirSync(to, {recursive: true});
for (const [copy, source] of Object.entries(PDF_FONT_SOURCES)) {
  copyFileSync(join(assets, source), join(to, copy));
}
