/**
 * Receipts (Spec #321 Req 37-40; Technical Decisions 1, 7, 8; L14, L21,
 * L22, L41; #332). Every payment and refund recorded through `writeMoney`
 * takes the next number from `moneyTally/current.nextReceipt` in the same
 * transaction and creates `receipts/{number}` (server only; read with
 * money.read) with what it records: the amounts, method and reference, and
 * the fee, donation and figures just after it.
 *
 * Then [onReceiptIssued] makes the PDF in the group's language (the
 * contact's account language, else the event's first), names and the
 * organizer's details added, stores it at
 * `events/{eventId}/receipts/{number}.pdf` (Storage metadata `groupId`, so
 * rules let the group's adults read it) and emails it to the contact
 * (`paymentReceipt` or `refundReceipt`, the PDF attached by its path).
 * [getReceipt] gives the PDF to the contact, a linked adult or money.read,
 * making it first if it is missing, so a failed render is never lost.
 */
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {onDocumentCreated} from "firebase-functions/v2/firestore";
import {logger} from "firebase-functions";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {getStorage} from "firebase-admin/storage";
import {withStructuredLogs} from "../utils/logging";
import {eventBySlug} from "../registration/registrationForm";
import {guestLanguage} from "../registration/rsvpDelivery";
import {contactEmail} from "../registration/contact";
import {registrationOf} from "../registration/registrationSettings";
import {hostingDomain} from "../account/signInLink";
import {requirePermission} from "../events/members";
import {eventTitleIn} from "../events/eventText";
import {resolveLabel} from "../notifications/labels";
import {OUTBOX, queuedEmailData} from "../mail/outbox";
import {renderPdf} from "../pdf/renderPdf";
import {moneyOf} from "./moneyOf";
import {receiptPdfPath, receiptsOf} from "./record";
import {ReceiptLanguage, ReceiptView, receiptHtml} from "./receiptHtml";

const db = () => getFirestore();
type Ref = FirebaseFirestore.DocumentReference;
type Data = FirebaseFirestore.DocumentData;

const num = (v: unknown): number => (typeof v === "number" && Number.isFinite(v) ? v : 0);
const str = (v: unknown): string => (typeof v === "string" ? v : "");

/** What making a receipt PDF needs; tests pass their own renderer. */
export interface ReceiptDeps {
  render: (html: string) => Promise<Buffer>;
}

let testDeps: ReceiptDeps | null = null;

/** Tests make PDFs with their own renderer (null puts the real one back). */
export function useReceiptRendererForTests(deps: ReceiptDeps | null): void {
  testDeps = deps;
}

const defaultDeps = (): ReceiptDeps => testDeps ?? {render: (html) => renderPdf(html)};

/** The language a group's receipts are in: the contact's, else the event's first. */
async function languageOf(registration: Data, event: Data): Promise<ReceiptLanguage> {
  const uid = str(registration.contactUid);
  if (uid) {
    const language = (await db().collection("users").doc(uid).get()).data()?.language;
    if (language === "gu" || language === "en") return language;
  }
  return guestLanguage(event);
}

/**
 * The receipt as printed: the stored record with names, age bands, session
 * names, the organizer's details and the event's words added.
 */
export async function receiptView(eventRef: Ref, receipt: Data, event: Data, registration: Data,
  language: ReceiptLanguage): Promise<ReceiptView> {
  const groupId = str(receipt.groupId);
  const [group, people] = await Promise.all([
    groupId ? eventRef.collection("groups").doc(groupId).get() : Promise.resolve(null),
    groupId ? eventRef.collection("participants").where("groupId", "==", groupId).get() : Promise.resolve(null),
  ]);
  const names = new Map((people?.docs ?? []).map((p) => [p.id, str(p.data().name)]));
  const contactUid = str(registration.contactUid);
  let contactName = (people?.docs ?? []).find((p) => contactUid && p.data().uid === contactUid)?.data().name;
  if (!contactName && contactUid) {
    contactName = (await eventRef.collection("profiles").doc(contactUid).get()).data()?.displayName;
  }
  const categories = new Map<string, string>(
    (Array.isArray(event.settings?.categories) ? event.settings.categories : [])
      .filter((c: Data) => typeof c?.id === "string")
      .map((c: Data) => [c.id as string, str(c.name)]));
  const fee = receipt.fee as Data | null;
  const sessionIds = [...new Set(((fee?.addOns ?? []) as Data[]).map((a) => str(a.sessionId)).filter(Boolean))];
  const sessions = sessionIds.length ?
    await db().getAll(...sessionIds.map((id) => eventRef.collection("sessions").doc(id))) : [];
  const sessionName = new Map(sessions.map((s) => [s.id, str(s.data()?.title)]));
  const money = moneyOf(event);
  const labels = event.labels as Record<string, unknown> | undefined;
  const policy = money.refundPolicy;
  return {
    language,
    kind: receipt.kind === "refund" ? "refund" : "payment",
    number: str(receipt.number),
    issuedAt: num(receipt.issuedAt),
    timeZone: str(event.timeZone) || "America/Chicago",
    currency: str(event.currency) || "USD",
    eventTitle: eventTitleIn(event, language),
    words: {fee: resolveLabel(labels, "fee", "one", language), group: resolveLabel(labels, "group", "one", language)},
    organization: {
      legalName: money.receipt.legalName, address: money.receipt.address, ein: money.receipt.ein,
      charity501c3: money.receipt.charity501c3,
    },
    groupName: str(group?.data()?.name),
    contactName: str(contactName),
    method: typeof receipt.method === "string" ? receipt.method : null,
    reference: typeof receipt.reference === "string" ? receipt.reference : null,
    amount: num(receipt.amount), feePart: num(receipt.feePart), donationPart: num(receipt.donationPart),
    fee: fee ? {
      lines: ((fee.lines ?? []) as Data[]).map((l) => ({
        name: names.get(str(l.personId)) ?? "", ageBand: categories.get(str(l.categoryId)) ?? null, amount: num(l.amount),
      })),
      addOns: ((fee.addOns ?? []) as Data[]).map((a) => ({
        session: sessionName.get(str(a.sessionId)) ?? "", name: names.get(str(a.personId)) ?? "", amount: num(a.amount),
      })),
      groupPrice: num(fee.groupPrice), capApplied: num(fee.capApplied),
      adjustments: ((fee.adjustments ?? []) as Data[]).map((a) => ({reason: str(a.reason), amount: num(a.amount)})),
      total: num(fee.total),
    } : null,
    noFee: receipt.noFee === true,
    paid: num(receipt.paid), refunded: num(receipt.refunded), balanceDue: num(receipt.balanceDue),
    donationReceived: num(receipt.donation?.received),
    refundPolicy: policy ? {steps: policy.steps, afterPercent: policy.afterPercent} : null,
  };
}

/** Everything a receipt is made from, read fresh. */
async function readReceipt(eventId: string, number: string) {
  const eventRef = db().collection("events").doc(eventId);
  const [receiptSnap, eventSnap] = await Promise.all([receiptsOf(eventRef).doc(number).get(), eventRef.get()]);
  if (!receiptSnap.exists || !eventSnap.exists) return null;
  const receipt = receiptSnap.data()!;
  const regSnap = await eventRef.collection("registrations").doc(str(receipt.registrationId)).get();
  return {eventRef, receiptRef: receiptSnap.ref, receipt, event: eventSnap.data()!, registration: regSnap.data() ?? {}};
}

/**
 * The receipt's PDF: the stored file, or made now, stored and noted on the
 * receipt (`status: ready`, `pdfPath`, `language`). Null when the receipt
 * does not exist.
 */
export async function ensureReceiptPdf(eventId: string, number: string, deps: ReceiptDeps = defaultDeps()):
  Promise<{pdf: Buffer; language: ReceiptLanguage} | null> {
  const read = await readReceipt(eventId, number);
  if (!read) return null;
  const path = receiptPdfPath(eventId, number);
  const file = getStorage().bucket().file(path);
  if (read.receipt.status === "ready" && (await file.exists())[0]) {
    const [pdf] = await file.download();
    return {pdf, language: read.receipt.language === "gu" ? "gu" : "en"};
  }
  const language = await languageOf(read.registration, read.event);
  try {
    const view = await receiptView(read.eventRef, read.receipt, read.event, read.registration, language);
    const pdf = await deps.render(receiptHtml(view));
    await file.save(pdf, {
      contentType: "application/pdf", resumable: false,
      metadata: {metadata: {groupId: str(read.receipt.groupId), registrationId: str(read.receipt.registrationId)}},
    });
    await read.receiptRef.update({
      status: "ready", pdfPath: path, language, renderedAt: FieldValue.serverTimestamp(), failure: FieldValue.delete(),
    });
    return {pdf, language};
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    await read.receiptRef.update({status: "failed", failure: message.slice(0, 500)});
    throw err;
  }
}

/**
 * Makes a new receipt's PDF and emails it to the contact once (Req 37):
 * the outbox message and the receipt's `emailId` are written together, so
 * a repeat never emails twice. A group with no contact or no address gets
 * no email; its receipt is still kept and downloadable.
 */
export async function issueReceipt(eventId: string, number: string, deps: ReceiptDeps = defaultDeps()):
  Promise<"emailed" | "noEmail" | "already" | "missing"> {
  const made = await ensureReceiptPdf(eventId, number, deps);
  if (!made) return "missing";
  const read = await readReceipt(eventId, number);
  if (!read) return "missing";
  if (read.receipt.emailId || read.receipt.noEmail === true) return "already";
  const to = await contactEmail(read.eventRef, read.registration, str(read.receipt.registrationId));
  if (!to) {
    await read.receiptRef.update({noEmail: true});
    return "noEmail";
  }
  const slug = registrationOf(read.event).slug;
  const link = slug ? `https://${hostingDomain()}/e/${slug}/registration` : `https://${hostingDomain()}`;
  return db().runTransaction(async (tx) => {
    const again = await tx.get(read.receiptRef);
    if (again.data()?.emailId) return "already";
    const outbox = db().collection(OUTBOX).doc();
    tx.set(outbox, queuedEmailData({
      to, uid: str(read.registration.contactUid) || null, language: made.language, eventId,
      template: read.receipt.kind === "refund" ? "refundReceipt" : "paymentReceipt",
      data: {eventTitle: str(read.event.title), number, link},
      attachments: [{path: receiptPdfPath(eventId, number), filename: `${number}.pdf`}],
    }));
    tx.update(read.receiptRef, {emailId: outbox.id});
    return "emailed";
  });
}

/** onReceiptIssued — makes and emails each new receipt (see the module comment). */
export const onReceiptIssued = onDocumentCreated(
  {document: "events/{eventId}/receipts/{number}", memory: "1GiB", cpu: 1, timeoutSeconds: 120, retry: false},
  async (event) => {
    try {
      await issueReceipt(event.params.eventId, event.params.number);
    } catch (err) {
      // Left `failed` on the receipt; getReceipt makes it when asked.
      logger.error("receipt failed", {op: "onReceiptIssued", eventId: event.params.eventId,
        number: event.params.number, error: err instanceof Error ? err.message : String(err)});
    }
  },
);

/** Whether [uid] may read the receipt as its group's contact or a linked adult. */
async function isGroupAdult(eventRef: Ref, receipt: Data, registration: Data, uid: string): Promise<boolean> {
  if (registration.contactUid === uid) return true;
  const groupId = str(receipt.groupId);
  if (!groupId) return false;
  const adults = (await eventRef.collection("groups").doc(groupId).get()).data()?.adultUids;
  return Array.isArray(adults) && adults.includes(uid);
}

/**
 * getReceipt — a receipt's PDF (Req 37): by `slug` for the group's contact
 * or a linked adult, or by `eventId` for them or money.read; `number` the
 * receipt number. Returns `{number, filename, pdf}` (base64). Refusals
 * `notFound`, `notAllowed`.
 */
export const getReceipt = onCall({memory: "1GiB", cpu: 1, timeoutSeconds: 60}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "getReceipt", uid, args: {slug: data.slug, eventId: data.eventId}}, async () => {
    const number = str(data.number);
    if (!/^[A-Z0-9-]{1,40}$/.test(number)) {
      throw new HttpsError("invalid-argument", "Choose a receipt.", {reason: "invalid"});
    }
    const eventRef = typeof data.eventId === "string" && data.eventId ?
      db().collection("events").doc(data.eventId) : (await eventBySlug(data.slug)).ref;
    const read = await readReceipt(eventRef.id, number);
    if (!read) throw new HttpsError("not-found", "We couldn't find this receipt.", {reason: "notFound"});
    if (!(await isGroupAdult(eventRef, read.receipt, read.registration, uid))) {
      await requirePermission(null, eventRef, read.event, uid, "money.read",
        "You can't see this receipt.").catch(() => {
        throw new HttpsError("permission-denied", "You can't see this receipt.", {reason: "notAllowed"});
      });
    }
    const made = await ensureReceiptPdf(eventRef.id, number);
    if (!made) throw new HttpsError("not-found", "We couldn't find this receipt.", {reason: "notFound"});
    return {number, filename: `${number}.pdf`, pdf: made.pdf.toString("base64")};
  });
});
