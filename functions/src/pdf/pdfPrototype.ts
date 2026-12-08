import {readFileSync} from "fs";
import {onRequest} from "firebase-functions/v2/https";
import {logger} from "firebase-functions/v2";
import {getStorage} from "firebase-admin/storage";
import {pdfFontNames, pdfPageCount} from "./pdfInspect";
import {PdfBrowserOptions, pdfBrowser, pdfBrowserLaunches, renderPdf} from "./renderPdf";
import {PDF_SAMPLES} from "./samples";

/**
 * The PDF prototype (Spec #321 Req 54, TD 7, #324): renders the sample
 * receipts and report, saves them to Storage under `pdfPrototype/` and
 * returns what it measured. Clients cannot read that folder (storage.rules
 * denies it); the owner opens the files from the console.
 */
export const PDF_PROTOTYPE_FOLDER = "pdfPrototype";

export interface PrototypeRender {
  name: string;
  path: string;
  ms: number;
  bytes: number;
  pages: number;
  fonts: string[];
}

export interface PrototypeReport {
  /** True when this run started the instance's browser. */
  coldStart: boolean;
  /** Time to start the browser, or 0 when it was already running. */
  launchMs: number;
  renders: PrototypeRender[];
  totalMs: number;
  /** The container's highest memory use seen during the run, in MiB. */
  peakMemoryMiB: number | null;
  /** The function process's own resident memory at the end, in MiB. */
  nodeRssMiB: number;
}

const MIB = 1024 * 1024;

/**
 * Memory the whole container uses, Chromium included, where the platform
 * says (cgroup v2, then v1); null elsewhere.
 */
function containerMemory(): number | null {
  for (const file of ["/sys/fs/cgroup/memory.current", "/sys/fs/cgroup/memory/memory.usage_in_bytes"]) {
    try {
      const value = Number(readFileSync(file, "utf8").trim());
      if (Number.isFinite(value)) return value;
    } catch {
      // Not on this platform.
    }
  }
  return null;
}

/** Renders the samples, saves each, and measures the run. */
export async function runPdfPrototype(browser: PdfBrowserOptions = {}): Promise<PrototypeReport> {
  let peak = containerMemory();
  const sampler = setInterval(() => {
    const now = containerMemory();
    if (now !== null && (peak === null || now > peak)) peak = now;
  }, 25);
  try {
    const started = Date.now();
    const launchesBefore = pdfBrowserLaunches();
    await pdfBrowser(browser);
    const coldStart = pdfBrowserLaunches() > launchesBefore;
    const launchMs = coldStart ? Date.now() - started : 0;

    const bucket = getStorage().bucket();
    const renders: PrototypeRender[] = [];
    for (const sample of PDF_SAMPLES) {
      const begun = Date.now();
      const pdf = await renderPdf(sample.html(), browser);
      const ms = Date.now() - begun;
      const path = `${PDF_PROTOTYPE_FOLDER}/${sample.name}.pdf`;
      await bucket.file(path).save(pdf, {contentType: "application/pdf", resumable: false});
      renders.push({name: sample.name, path, ms, bytes: pdf.length, pages: pdfPageCount(pdf), fonts: pdfFontNames(pdf)});
    }
    const last = containerMemory();
    if (last !== null && (peak === null || last > peak)) peak = last;
    return {
      coldStart,
      launchMs,
      renders,
      totalMs: Date.now() - started,
      peakMemoryMiB: peak === null ? null : Math.round(peak / MIB),
      nodeRssMiB: Math.round(process.memoryUsage().rss / MIB),
    };
  } finally {
    clearInterval(sampler);
  }
}

/** Only dev and the emulators' demo projects run the prototype. */
export function prototypeAllowed(project: string | undefined): boolean {
  return project === "crewpoint-dev" || (project?.startsWith("demo-") ?? false);
}

/**
 * Called by the owner or Claude with an identity token (`invoker: private`,
 * so only project accounts with the invoker role reach it). Memory, timeout
 * and instances come from the measurements in docs/ops/pdf-rendering.md.
 */
export const renderPdfPrototype = onRequest(
  {memory: "1GiB", cpu: 1, timeoutSeconds: 60, maxInstances: 1, concurrency: 1, invoker: "private"},
  async (_req, res) => {
    if (!prototypeAllowed(process.env.GCLOUD_PROJECT)) {
      res.status(404).send("Not found");
      return;
    }
    try {
      const report = await runPdfPrototype();
      logger.info("pdfPrototype", report);
      res.status(200).json(report);
    } catch (error) {
      logger.error("pdfPrototype failed", error);
      res.status(500).json({error: String(error)});
    }
  },
);
