/**
 * Zelle and check reports (Spec #321 Req 20, 21, 45; L10; #328), the only
 * money input a family creates:
 *
 * - `reportPayment` (the contact or a linked adult, by the event's link
 *   name): "I paid by Zelle" (amount, date, optional sender name) or "I'm
 *   mailing a check" (amount, date, number) makes a pending report in
 *   `events/{id}/paymentReports/{reportId}` (the ID a hash of the
 *   `idempotencyKey`, so a retry makes nothing new) and adds its fee part
 *   to the registration's `pending`. Pending money is shown apart, never
 *   counts as paid and pauses reminders (`owesReminder`).
 * - `confirmPaymentReport` (money.record): the amount actually received,
 *   which may differ from the report, split between fee and donation as
 *   Finance says (fee first by default), recorded as a ledger payment.
 * - `rejectPaymentReport` (money.record): a reason; the pending money goes,
 *   so the group is unpaid again (or partly paid), and the contact is
 *   emailed `paymentReportRejected` in their language.
 *
 * Reports are read with money.read and written only here (rules). Each
 * step is logged in the registration's `changes` without amounts.
 */
import {createHash} from "crypto";
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {FieldValue, getFirestore, Timestamp} from "firebase-admin/firestore";
import {withStructuredLogs} from "../utils/logging";
import {requirePermission} from "../events/members";
import {clock} from "../utils/clock";
import {enqueueEmail} from "../mail/outbox";
import {hostingDomain} from "../account/signInLink";
import {eventBySlug} from "../registration/registrationForm";
import {findMyRegistration} from "../registration/myGroups";
import {registrationOf} from "../registration/registrationSettings";
import {contactEmail} from "../registration/contact";
import {moneyDoc, storedFeeOf} from "./fees";
import {formMoneyOf, moneyOf} from "./moneyOf";
import {suggestedRefund} from "./refundPolicy";
import {cardOffered, openCheckoutOf} from "./checkout";
import {figuresOf, readMoneyContext, writeMoney} from "./record";
import {allocatePayment, moneyState} from "./state";

const db = () => getFirestore();
type Ref = FirebaseFirestore.DocumentReference;
type Data = FirebaseFirestore.DocumentData;

/** The largest amount one report may carry: $100,000. */
const MAX_AMOUNT = 10_000_000;
export const REPORT_METHODS = ["zelle", "check"] as const;
/** Statuses whose fee is owed, so a family may report paying it. */
const OWING = new Set(["submitted", "pending"]);

const num = (v: unknown): number => (typeof v === "number" && Number.isFinite(v) ? v : 0);
const millis = (v: unknown): number | null => (v instanceof Timestamp ? v.toMillis() : null);
const invalid = (problems: string[]) =>
  new HttpsError("invalid-argument", "Some details need checking.", {reason: "invalid", problems});

export const reportsOf = (eventRef: Ref) => eventRef.collection("paymentReports");

/** A report's reference for an idempotency key: its ID is the key's hash. */
export const reportRef = (eventRef: Ref, key: string): Ref =>
  reportsOf(eventRef).doc(createHash("sha256").update(`report:${key}`).digest("hex").slice(0, 40));

/**
 * The latest date anywhere on Earth today (UTC+14), so a family west of
 * the event is never refused today's date.
 */
export function latestToday(now: number): string {
  return new Date(now + 14 * 3600_000).toISOString().slice(0, 10);
}

function validDate(v: unknown): v is string {
  if (typeof v !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(v)) return false;
  const d = new Date(`${v}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === v;
}

function readText(v: unknown, max: number): string | null | false {
  if (v === undefined || v === null) return null;
  if (typeof v !== "string" || v.trim().length > max) return false;
  return v.trim() || null;
}

/**
 * What is wrong with a report (Req 16a): an amount of $0 or less or above
 * 10 times the amount to pay, a missing or future date, a check without a
 * number, a sender name or number too long.
 */
export function reportProblems(data: Data, amountToPay: number, now: number): string[] {
  const amount = data.amount;
  const problems: string[] = [];
  if (!REPORT_METHODS.includes(data.method)) problems.push("method");
  if (!Number.isInteger(amount) || (amount as number) <= 0 || (amount as number) > MAX_AMOUNT ||
      (amount as number) > 10 * amountToPay) problems.push("amount");
  if (!validDate(data.sentOn) || data.sentOn > latestToday(now)) problems.push("sentOn");
  if (readText(data.senderName, 100) === false) problems.push("senderName");
  const number = readText(data.checkNumber, 30);
  if (number === false || (data.method === "check" && !number)) problems.push("checkNumber");
  return problems;
}

/**
 * reportPayment — the contact or a linked adult reports sending Zelle or
 * mailing a check (Req 20): `slug`, `method`, `amount` (cents), `sentOn`
 * (YYYY-MM-DD), `senderName` (Zelle, optional), `checkNumber` (check),
 * `idempotencyKey`. Refusals: `notRegistered`, `wrongStatus` (a group not
 * owing its fee: waitlisted, cancelled), `notPriced`, `invalid`.
 */
export const reportPayment = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "reportPayment", uid, args: {slug: data.slug, method: data.method}}, async () => {
    const key = typeof data.idempotencyKey === "string" ? data.idempotencyKey.trim() : "";
    if (key.length < 8 || key.length > 128) throw invalid(["idempotencyKey"]);
    const {ref: eventRef} = await eventBySlug(data.slug);
    return db().runTransaction(async (tx) => {
      const ref = reportRef(eventRef, key);
      const [existing, found] = await Promise.all([tx.get(ref), findMyRegistration(tx, eventRef, uid)]);
      if (!found) {
        throw new HttpsError("permission-denied", "You don't have a registration here.", {reason: "notRegistered"});
      }
      if (existing.exists) return {reportId: ref.id, repeated: true};
      const read = await readMoneyContext(tx, eventRef, found.id);
      if (!read) throw new HttpsError("not-found", "We couldn't find this registration.");
      if (!OWING.has(read.ctx.registrationStatus)) {
        throw new HttpsError("failed-precondition", "This group doesn't owe its fee.",
          {reason: "wrongStatus", status: read.ctx.registrationStatus});
      }
      const figures = storedFeeOf(read.ctx.money) ? figuresOf(read.ctx.money, read.ctx.registrationStatus) : null;
      if (!figures) throw new HttpsError("failed-precondition", "This group has no fee.", {reason: "notPriced"});
      const state = moneyState(figures);
      const problems = reportProblems(data, state.amountToPay, clock.now());
      if (problems.length) throw invalid(problems);

      const amount = data.amount as number;
      // The part of the fee this report would pay, so Outstanding and the
      // status leave it apart until Finance decides.
      const pendingPart = Math.min(amount, Math.max(0, state.balanceDue - figures.pending));
      const now = FieldValue.serverTimestamp();
      tx.create(ref, {
        registrationId: found.id,
        groupId: found.data()?.groupId ?? null,
        method: data.method,
        amount,
        sentOn: data.sentOn,
        senderName: data.method === "zelle" ? readText(data.senderName, 100) || null : null,
        checkNumber: data.method === "check" ? readText(data.checkNumber, 30) : null,
        pendingPart,
        status: "pending",
        reportedBy: uid,
        reportedAt: now,
        idempotencyKey: key,
      });
      writeMoney(tx, read.ctx, {pending: figures.pending + pendingPart});
      tx.set(read.ctx.regRef.collection("changes").doc(), {
        at: now, by: uid, action: "paymentReported", method: data.method,
      });
      return {reportId: ref.id, repeated: false};
    });
  });
});

const RECORD = "Only people who record payments can do this.";

/** The caller and event, checked for money.record, and the report's ID. */
async function decideCall(uid: string | undefined, data: Data) {
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const eventId = typeof data.eventId === "string" ? data.eventId : "";
  const reportId = typeof data.reportId === "string" ? data.reportId : "";
  if (!eventId) throw new HttpsError("invalid-argument", "eventId is required.");
  if (!reportId) throw invalid(["reportId"]);
  const eventRef = db().collection("events").doc(eventId);
  const event = await eventRef.get();
  if (!event.exists) throw new HttpsError("not-found", "We couldn't find this event.");
  await requirePermission(null, eventRef, event.data()!, uid, "money.record", RECORD);
  return {eventRef, event: event.data()!, reportId};
}

/**
 * Reads a report and its registration's money in [tx]. A report already
 * decided the same way returns `repeated`; the other way, `wrongStatus`.
 */
async function readReport(tx: FirebaseFirestore.Transaction, eventRef: Ref, reportId: string, wanted: string) {
  const report = await tx.get(reportsOf(eventRef).doc(reportId));
  if (!report.exists) throw new HttpsError("not-found", "We couldn't find this report.", {reason: "notFound"});
  const r = report.data()!;
  const read = await readMoneyContext(tx, eventRef, String(r.registrationId));
  if (!read) throw new HttpsError("not-found", "We couldn't find this registration.");
  if (r.status === wanted) return {report, r, read, repeated: true};
  if (r.status !== "pending") {
    throw new HttpsError("failed-precondition", "This report was already decided.",
      {reason: "wrongStatus", status: r.status});
  }
  return {report, r, read, repeated: false};
}

/**
 * confirmPaymentReport — money.record confirms a pending report with the
 * `amount` actually received (cents, Req 21; C-15) and optionally its
 * `donationPart` (else fee first, donation last), as a ledger payment.
 */
export const confirmPaymentReport = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "confirmPaymentReport", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const amount = data.amount;
    const donationPart = data.donationPart;
    const problems = [
      ...(Number.isInteger(amount) && (amount as number) > 0 && (amount as number) <= MAX_AMOUNT ? [] : ["amount"]),
      ...(donationPart === undefined || donationPart === null ||
        (Number.isInteger(donationPart) && (donationPart as number) >= 0 && (donationPart as number) <= (amount as number)) ?
        [] : ["donationPart"]),
    ];
    if (problems.length) throw invalid(problems);
    const {eventRef, reportId} = await decideCall(uid, data);
    return db().runTransaction(async (tx) => {
      const {report, r, read, repeated} = await readReport(tx, eventRef, reportId, "confirmed");
      if (repeated) return {repeated: true, status: read.ctx.money?.status ?? null};
      const figures = figuresOf(read.ctx.money, read.ctx.registrationStatus);
      if (!figures) throw new HttpsError("failed-precondition", "This group has no fee.", {reason: "notPriced"});
      const pending = Math.max(0, figures.pending - num(r.pendingPart));
      // Split against the balance without this report's pending part.
      const state = moneyState({...figures, pending});
      const split = typeof donationPart === "number" ?
        {feePart: (amount as number) - donationPart, donationPart} :
        allocatePayment(amount as number, {
          balanceDue: state.balanceDue, donationOwed: figures.donationPledged - figures.donationReceived,
        });
      const donation = (read.ctx.money?.donation ?? {}) as Data;
      const after = writeMoney(tx, read.ctx, {
        paid: figures.paid + split.feePart,
        pending,
        ...(split.donationPart ? {donation: {...donation, received: figures.donationReceived + split.donationPart}} : {}),
      }, [{
        kind: "payment", method: String(r.method), amount: amount as number, ...split,
        reference: r.method === "check" ? r.checkNumber ?? null : r.senderName ?? null,
        reason: null, by: uid!, idempotencyKey: `report:${reportId}`, extra: {reportId},
      }]);
      const now = FieldValue.serverTimestamp();
      tx.update(report.ref, {
        status: "confirmed", received: amount, feePart: split.feePart, donationPart: split.donationPart,
        decidedBy: uid, decidedAt: now,
      });
      tx.set(read.ctx.regRef.collection("changes").doc(), {
        at: now, by: uid, action: "paymentReportConfirmed", method: r.method,
      });
      return {repeated: false, status: after?.status ?? null};
    });
  });
});

/**
 * rejectPaymentReport — money.record rejects a pending report with a
 * `reason` (Req 21; C-14): its pending money goes and the contact is
 * emailed in their language.
 */
export const rejectPaymentReport = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "rejectPaymentReport", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const reason = readText(data.reason, 200);
    if (!reason) throw invalid(["reason"]);
    const {eventRef, event, reportId} = await decideCall(uid, data);
    const outcome = await db().runTransaction(async (tx) => {
      const {report, r, read, repeated} = await readReport(tx, eventRef, reportId, "rejected");
      if (repeated) return {repeated: true, status: read.ctx.money?.status ?? null, registration: read.registration};
      const pending = Math.max(0, num(read.ctx.money?.pending) - num(r.pendingPart));
      const after = writeMoney(tx, read.ctx, {pending});
      const now = FieldValue.serverTimestamp();
      tx.update(report.ref, {status: "rejected", rejectReason: reason, decidedBy: uid, decidedAt: now});
      tx.set(read.ctx.regRef.collection("changes").doc(), {
        at: now, by: uid, action: "paymentReportRejected", method: r.method,
      });
      return {repeated: false, status: after?.status ?? null, registration: read.registration,
        registrationId: read.ctx.regRef.id};
    });
    if (!outcome.repeated && outcome.registrationId) {
      const to = await contactEmail(eventRef, outcome.registration, outcome.registrationId);
      if (to) {
        const link = `https://${hostingDomain()}/e/${registrationOf(event).slug}/registration`;
        await enqueueEmail(db(), {
          to, uid: outcome.registration.contactUid ?? null, eventId: eventRef.id, template: "paymentReportRejected",
          push: true, deepLink: link,
          data: {eventTitle: String(event.title ?? ""), reason: reason as string, link},
        });
      }
    }
    return {repeated: outcome.repeated, status: outcome.status};
  });
});

/** A report as Finance and the family see it. */
function reportView(id: string, r: Data) {
  return {
    id, method: String(r.method ?? ""), amount: num(r.amount), sentOn: String(r.sentOn ?? ""),
    senderName: r.senderName ?? null, checkNumber: r.checkNumber ?? null, status: String(r.status ?? ""),
    reason: r.rejectReason ?? null, received: typeof r.received === "number" ? r.received : null,
    reportedAt: millis(r.reportedAt),
  };
}

/** A registration's reports, newest first. */
export async function reportViews(eventRef: Ref, registrationId: string) {
  const snap = await reportsOf(eventRef).where("registrationId", "==", registrationId)
    .orderBy("reportedAt", "desc").limit(50).get();
  return snap.docs.map((d) => reportView(d.id, d.data()));
}

/**
 * A family's own money for My registration (Req 45; L32), through
 * `getMyRegistration`: the fee by person, the donation, payments and
 * refunds from the ledger, their reports (pending and rejected; confirmed
 * ones are payments), the figures and status, and the ways to pay with
 * Zelle and check details and the refund policy, whether card is offered
 * (`cardOffered`) and the open card payment page (`checkout`, #330), the
 * policy's refund if cancelled now (`cancelRefund`) and the refund request
 * (`refundRequest`, #333). Null without a fee.
 */
export async function ownMoney(eventRef: Ref, event: Data, registrationId: string, names: Map<string, {
  name: string; categoryId: string | null;
}>) {
  const regRef = eventRef.collection("registrations").doc(registrationId);
  const [moneySnap, ledger, reports, account] = await Promise.all([
    moneyDoc(regRef).get(),
    eventRef.collection("ledger").where("registrationId", "==", registrationId).orderBy("at", "desc").limit(50).get(),
    reportViews(eventRef, registrationId),
    eventRef.collection("moneyAccount").doc("current").get(),
  ]);
  const m = moneySnap.data();
  const fee = storedFeeOf(m);
  if (!m || !fee) return null;
  const categories = new Map<string, string>(
    (Array.isArray(event.settings?.categories) ? event.settings.categories : [])
      .filter((c: Data) => typeof c?.id === "string")
      .map((c: Data) => [c.id as string, String(c.name ?? "")]));
  return {
    currency: typeof event.currency === "string" ? event.currency : "USD",
    fee: {
      lines: fee.lines.map((l) => ({
        personId: l.personId, name: names.get(l.personId)?.name ?? "",
        categoryId: l.categoryId ?? names.get(l.personId)?.categoryId ?? null,
        category: categories.get(l.categoryId ?? names.get(l.personId)?.categoryId ?? "") ?? null, amount: l.amount,
      })),
      addOns: fee.addOns.map((a) => ({sessionId: a.sessionId, name: names.get(a.personId)?.name ?? "", amount: a.amount})),
      groupPrice: fee.groupPrice, capApplied: fee.capApplied, adjustments: fee.adjustments, total: fee.total,
    },
    noFee: m.noFee === true,
    donation: {
      pledged: num(m.donation?.pledged), processingHelp: num(m.donation?.processingHelp),
      received: num(m.donation?.received),
    },
    paid: num(m.paid), refunded: num(m.refunded), pending: num(m.pending),
    balanceDue: num(m.balanceDue), amountToPay: num(m.amountToPay), refundDue: num(m.refundDue),
    status: typeof m.status === "string" ? m.status : null,
    payments: ledger.docs
      .filter((d) => ["payment", "refund", "refundReversed"].includes(String(d.data().kind)))
      .map((d) => {
        const e = d.data();
        return {
          id: d.id, kind: String(e.kind), method: e.method ?? null, amount: num(e.amount), at: millis(e.at),
          receiptNumber: typeof e.receiptNumber === "string" ? e.receiptNumber : null,
        };
      }),
    reports: reports.filter((r) => r.status !== "confirmed"),
    ways: formMoneyOf(event, account.data()?.status === "ready"),
    // Card offered at all, Ready or not (Req 16a), and the open payment page.
    cardOffered: cardOffered(event),
    checkout: openCheckoutOf(m, clock.now()),
    // What cancelling now would ask back under the refund policy, and the
    // cancellation's request once made (Req 32, 33c; #333).
    cancelRefund: num(m.paid) - num(m.refunded) > 0 ? suggestedRefund({
      policy: moneyOf(event).refundPolicy, feePaid: num(m.paid) - num(m.refunded), at: clock.now(), by: "group",
      cardFeeParts: ledger.docs.filter((d) => d.data().kind === "payment" && d.data().method === "card")
        .map((d) => num(d.data().feePart)),
    }) : null,
    refundRequest: refundRequestView(m.refundRequest),
  };
}

/** A stored refund request for the app (#333), or null. */
export function refundRequestView(request: unknown) {
  if (!request || typeof request !== "object") return null;
  const r = request as Data;
  return {
    amount: num(r.amount), suggested: r.suggested === "full" ? "full" : "policy", percent: num(r.percent),
    at: num(r.at), status: r.status === "refunded" || r.status === "dismissed" ? r.status : "open",
    reason: typeof r.reason === "string" ? r.reason : null,
  };
}
