/**
 * Refunds (Spec #321 Req 31-33, 33c, 35; Technical Decision 3; L15, L16,
 * L35, L40, L43; #333). Nothing is ever refunded on its own: a cancellation
 * only stores a refund request, and Finance issues every refund.
 *
 * - A cancellation with fee money paid stores `refundRequest` on the
 *   registration's money document (`amount` suggested, `suggested` `policy`
 *   for a family or `full` for the committee or a cancelled event, `percent`,
 *   `at`, `by`, `status` open), shown under Refund due until Finance
 *   refunds (`refunded`) or dismisses it (`dismissed`, with `reason`,
 *   `closedAt`, `closedBy`). Donations are never in it (L40).
 * - `issueRefund` (money.refund) refunds full or part: by card through the
 *   gateway to the original card (newest card payment first, never more
 *   than is left of each), or recorded for cash, check or Zelle with its
 *   reference. Each is one ledger `refund` entry (a numbered refund
 *   receipt follows, `receipts.ts`), a change log entry without amounts,
 *   and closes an open request. It comes off the fee unless Finance sends
 *   `donationPart`.
 * - `dismissRefundRequest` (money.refund) closes a request with a reason.
 * - `getRefundsDue` (money.read) lists every registration with a refund
 *   due or an open request, found by `refundOwed` on the registration.
 */
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {getAuth} from "firebase-admin/auth";
import {logger} from "firebase-functions";
import {withStructuredLogs} from "../utils/logging";
import {holdersOf, requirePermission} from "../events/members";
import {clock} from "../utils/clock";
import {hostingDomain} from "../account/signInLink";
import {enqueueEmail, normaliseEmail} from "../mail/outbox";
import {moneyDoc} from "./fees";
import {moneyOf} from "./moneyOf";
import {ledgerRef, MoneyContext, readMoneyContext, requestStateOf, writeMoney} from "./record";
import {policyPercent, suggestedRefund} from "./refundPolicy";
import {GatewayRefused, paymentGateway, STRIPE_SECRET_KEY, StripeError} from "./gateway";
import {projectTag} from "./stripeAccount";
import {checkoutsOf} from "./checkout";

const db = () => getFirestore();
type Ref = FirebaseFirestore.DocumentReference;
type Tx = FirebaseFirestore.Transaction;
type Data = FirebaseFirestore.DocumentData;

/** The largest refund: $100,000. */
const MAX_AMOUNT = 10_000_000;
export const REFUND_METHODS = ["card", "cash", "check", "zelle"] as const;
type RefundMethod = typeof REFUND_METHODS[number];
/** How long one refund holds the registration while Stripe answers. */
const LOCK_MS = 2 * 60_000;

const num = (v: unknown): number => (typeof v === "number" && Number.isFinite(v) ? v : 0);
const refuse = (code: "failed-precondition" | "invalid-argument" | "not-found", reason: string, message: string,
  extra: Data = {}) => new HttpsError(code, message, {reason, ...extra});
const invalid = (problems: string[]) =>
  new HttpsError("invalid-argument", "Some details need checking.", {reason: "invalid", problems});

/** A card payment that can still be refunded. */
export interface CardPayment {
  entryId: string;
  paymentIntent: string;
  sessionId: string | null;
  /** The fee part of the payment, for the policy's card fee. */
  feePart: number;
  /** What is left to refund of it. */
  left: number;
  /** When it was recorded, for newest first. */
  at: number;
}

/**
 * The registration's card payments with what is left of each, newest
 * first, including payments moved in from merged registrations (#333).
 * In [tx] when given, else read directly.
 */
export async function readCardPayments(tx: Tx | null, eventRef: Ref, registrationId: string): Promise<CardPayment[]> {
  const ledger = eventRef.collection("ledger");
  const get = (q: FirebaseFirestore.Query) => tx ? tx.get(q) : q.get();
  const own = await get(ledger.where("registrationId", "==", registrationId));
  const from = own.docs.filter((d) => d.data().kind === "transfer" && typeof d.data().from === "string")
    .map((d) => String(d.data().from));
  const merged = from.length ?
    await Promise.all(from.map((id) => get(ledger.where("registrationId", "==", id)))) : [];
  const entries = [...own.docs, ...merged.flatMap((q) => q.docs)];
  const refunded = new Map<string, number>();
  for (const d of entries) {
    const of = d.data().refundOf;
    if (d.data().kind !== "refund" || !Array.isArray(of)) continue;
    for (const part of of as Data[]) {
      refunded.set(String(part.entryId), (refunded.get(String(part.entryId)) ?? 0) + num(part.amount));
    }
  }
  return entries
    .filter((d) => d.data().kind === "payment" && d.data().method === "card" && typeof d.data().reference === "string")
    .map((d) => {
      const e = d.data();
      return {
        entryId: d.id, paymentIntent: String(e.reference),
        sessionId: typeof e.checkoutSessionId === "string" ? e.checkoutSessionId : null,
        feePart: num(e.feePart), left: num(e.amount) - (refunded.get(d.id) ?? 0),
        at: typeof e.at?.toMillis === "function" ? e.at.toMillis() : 0,
      };
    })
    .filter((p) => p.left > 0)
    .sort((a, b) => b.at - a.at);
}

/** How [amount] is taken from [payments], newest first, or null when they hold less. */
export function planCardRefund(payments: CardPayment[], amount: number): {payment: CardPayment; amount: number}[] | null {
  const parts: {payment: CardPayment; amount: number}[] = [];
  let left = amount;
  for (const p of payments) {
    if (left <= 0) break;
    const take = Math.min(p.left, left);
    parts.push({payment: p, amount: take});
    left -= take;
  }
  return left > 0 ? null : parts;
}

/**
 * The refund request a cancellation stores (Req 32, 33c; L35), as a change
 * for [writeMoney], or null when no fee money was paid. [by] is `group`
 * for a family's own cancellation (the policy's amount), `committee` for
 * the committee or a cancelled event (everything paid).
 */
export function requestOnCancel(ctx: MoneyContext, {by, uid, at, policy, cardPayments}: {
  by: "group" | "committee"; uid: string; at: number;
  policy: ReturnType<typeof moneyOf>["refundPolicy"]; cardPayments: CardPayment[];
}): Data | null {
  const feePaid = num(ctx.money?.paid) - num(ctx.money?.refunded);
  if (feePaid <= 0) return null;
  const amount = suggestedRefund({policy, feePaid, cardFeeParts: cardPayments.map((p) => p.feePart), at, by});
  return {
    refundRequest: {
      amount, suggested: by === "committee" ? "full" : "policy",
      percent: by === "committee" ? 100 : policyPercent(policy, at),
      at, by: uid, status: "open",
    },
  };
}

/**
 * Emails (and pushes) everyone who handles refunds that a family asked for
 * one (Req 32): the group's name and a link, never an amount.
 */
export async function alertRefundRequested(eventRef: Ref, groupId: string): Promise<void> {
  const [event, group] = await Promise.all([eventRef.get(), eventRef.collection("groups").doc(groupId).get()]);
  const link = `https://${hostingDomain()}/dashboard/event/${eventRef.id}/people/registration/${groupId}`;
  for (const uid of await holdersOf(eventRef, "money.refund")) {
    let to: string | null = null;
    try {
      to = normaliseEmail((await getAuth().getUser(uid)).email);
    } catch {
      to = null;
    }
    if (!to) continue;
    await enqueueEmail(db(), {
      to, uid, eventId: eventRef.id, template: "refundRequested", push: true, deepLink: link,
      data: {eventTitle: String(event.data()?.title ?? ""), groupName: String(group.data()?.name ?? ""), link},
    });
  }
}

function readKey(data: Data): string {
  const key = typeof data.idempotencyKey === "string" ? data.idempotencyKey.trim() : "";
  if (key.length < 8 || key.length > 128) throw invalid(["idempotencyKey"]);
  return key;
}

function readText(v: unknown, max: number): string | null | false {
  if (v === undefined || v === null) return null;
  if (typeof v !== "string" || v.trim().length > max) return false;
  return v.trim() || null;
}

async function refundCall(uid: string | undefined, data: Data, permission: "money.refund" | "money.read") {
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const eventId = typeof data.eventId === "string" ? data.eventId : "";
  if (!eventId) throw new HttpsError("invalid-argument", "eventId is required.");
  const eventRef = db().collection("events").doc(eventId);
  const event = await eventRef.get();
  if (!event.exists) throw new HttpsError("not-found", "We couldn't find this event.");
  await requirePermission(null, eventRef, event.data()!, uid, permission,
    permission === "money.refund" ? "Only people who handle refunds can do this." :
      "You don't have permission to see this event's money.");
  return {eventRef, event: event.data()!};
}

/** A request closed by a refund or dismissal. */
const closed = (request: Data, status: "refunded" | "dismissed", uid: string, reason: string | null): Data =>
  ({...request, status, closedAt: clock.now(), closedBy: uid, ...(reason ? {reason} : {})});

/**
 * issueRefund — money.refund refunds a registration (Req 33): `eventId`,
 * `registrationId`, `amount` (cents), `method` (card, cash, check, zelle),
 * `reference` (required for check and Zelle; set by Stripe for card),
 * optional `donationPart` (cents of it taken from the donation, L40) and
 * `reason`, and an `idempotencyKey`. Refusals: `invalid`, `notPaid` (no
 * money moved), `tooMuch` (more than the fee or donation paid, with
 * `fee` and `donation`), `cardTooMuch` (more than is left of the card
 * payments, with `card`), `refundInProgress`, `stripeUnavailable`.
 * Returns `{repeated, status}`.
 */
export const issueRefund = onCall({timeoutSeconds: 60, secrets: [STRIPE_SECRET_KEY]}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "issueRefund", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const amount = data.amount;
    const donationPart = data.donationPart === undefined || data.donationPart === null ? 0 : data.donationPart;
    const method = data.method as RefundMethod;
    const reference = readText(data.reference, 100);
    const reason = readText(data.reason, 200);
    const okAmount = Number.isInteger(amount) && (amount as number) > 0 && (amount as number) <= MAX_AMOUNT;
    const problems = [
      ...(okAmount ? [] : ["amount"]),
      ...(Number.isInteger(donationPart) && (donationPart as number) >= 0 &&
        (!okAmount || (donationPart as number) <= (amount as number)) ? [] : ["donationPart"]),
      ...(REFUND_METHODS.includes(method) ? [] : ["method"]),
      ...(reference === false || ((method === "check" || method === "zelle") && !reference) ? ["reference"] : []),
      ...(reason === false ? ["reason"] : []),
    ];
    if (problems.length) throw invalid(problems);
    const registrationId = typeof data.registrationId === "string" ? data.registrationId : "";
    if (!registrationId) throw invalid(["registrationId"]);
    const key = readKey(data);
    const {eventRef} = await refundCall(uid, data, "money.refund");
    const entryKey = `refund:${key}`;
    const feePart = (amount as number) - (donationPart as number);
    const now = clock.now();

    // What to refund, and the card payments it comes from, read together;
    // the registration is held for this refund while Stripe answers.
    const plan = await db().runTransaction(async (tx) => {
      const existing = await tx.get(ledgerRef(eventRef, entryKey));
      const read = await readMoneyContext(tx, eventRef, registrationId);
      if (!read) throw refuse("not-found", "notFound", "We couldn't find this registration.");
      if (existing.exists) return {repeated: true as const};
      const money = read.ctx.money;
      const fee = num(money?.paid) - num(money?.refunded);
      const donation = num(money?.donation?.received);
      if (!money || (fee <= 0 && donation <= 0)) {
        throw refuse("failed-precondition", "notPaid", "Nothing has been paid to refund.");
      }
      if (feePart > fee || (donationPart as number) > donation) {
        throw refuse("failed-precondition", "tooMuch", "That's more than was paid.", {fee, donation});
      }
      const lock = money.refundLock as Data | undefined;
      if (lock && lock.key !== key && num(lock.at) > now - LOCK_MS) {
        throw refuse("failed-precondition", "refundInProgress", "Another refund is being made. Try again in a minute.");
      }
      let parts: {payment: CardPayment; amount: number; accountId: string}[] = [];
      if (method === "card") {
        const payments = await readCardPayments(tx, eventRef, registrationId);
        const planned = planCardRefund(payments, amount as number);
        if (!planned) {
          throw refuse("failed-precondition", "cardTooMuch", "That's more than is left of the card payments.",
            {card: payments.reduce((s, p) => s + p.left, 0)});
        }
        const pages = await Promise.all(planned.map((p) => p.payment.sessionId ?
          tx.get(checkoutsOf(eventRef).doc(p.payment.sessionId)) : Promise.resolve(null)));
        parts = planned.map((p, i) => ({...p, accountId: String(pages[i]?.data()?.accountId ?? "")}));
        if (parts.some((p) => !p.accountId)) {
          throw refuse("failed-precondition", "stripeUnavailable", "We couldn't find the card payment at Stripe.");
        }
      }
      tx.update(moneyDoc(read.ctx.regRef), {refundLock: {key, at: now}});
      return {repeated: false as const, parts};
    });
    if (plan.repeated) return {repeated: true, status: null};

    // Card refunds at Stripe, each with its own key, so a retry asks again safely.
    const made: Data[] = [];
    try {
      for (const [i, p] of plan.parts.entries()) {
        const refund = await paymentGateway().createRefund({
          accountId: p.accountId, paymentIntent: p.payment.paymentIntent, amount: p.amount,
          metadata: {eventId: eventRef.id, registrationId, project: projectTag(), refundKey: key},
          idempotencyKey: `refund-${projectTag()}-${eventRef.id}-${key}-${i}`,
        });
        made.push({entryId: p.payment.entryId, paymentIntent: p.payment.paymentIntent, amount: p.amount,
          stripeRefundId: refund.id, stripeStatus: refund.status});
      }
    } catch (e) {
      if (e instanceof GatewayRefused || e instanceof StripeError) {
        logger.error("issueRefund: Stripe refused", {error: (e as Error).message, made: made.length});
        if (made.length === 0) {
          await moneyDoc(eventRef.collection("registrations").doc(registrationId))
            .update({refundLock: FieldValue.delete()}).catch(() => undefined);
        }
        throw refuse("failed-precondition", "stripeUnavailable", "Stripe couldn't make the refund. Try again.");
      }
      throw e;
    }

    return db().runTransaction(async (tx) => {
      const existing = await tx.get(ledgerRef(eventRef, entryKey));
      const read = await readMoneyContext(tx, eventRef, registrationId);
      if (!read) throw refuse("not-found", "notFound", "We couldn't find this registration.");
      if (existing.exists) return {repeated: true, status: (read.ctx.money?.status as string | undefined) ?? null};
      const money = read.ctx.money ?? {};
      const donation = (money.donation ?? {}) as Data;
      const request = money.refundRequest as Data | undefined;
      const state = writeMoney(tx, read.ctx, {
        refunded: num(money.refunded) + feePart,
        ...(donationPart ? {donation: {
          ...donation,
          received: num(donation.received) - (donationPart as number),
          pledged: Math.max(0, num(donation.pledged) - (donationPart as number)),
        }} : {}),
        ...(requestStateOf(request) === "open" ? {refundRequest: closed(request!, "refunded", uid!, null)} : {}),
        refundLock: FieldValue.delete(),
      }, [{
        kind: "refund", method, amount: amount as number, feePart, donationPart: donationPart as number,
        reference: method === "card" ? made.map((m) => m.stripeRefundId).join(", ") : reference || null,
        reason: reason || null, by: uid!, idempotencyKey: entryKey,
        extra: method === "card" ? {refundOf: made} : undefined,
      }]);
      tx.set(read.ctx.regRef.collection("changes").doc(), {
        at: FieldValue.serverTimestamp(), by: uid, action: "refundIssued", method,
      });
      return {repeated: false, status: state?.status ?? null};
    });
  });
});

/**
 * dismissRefundRequest — money.refund closes an open refund request
 * without refunding, with a `reason` (Req 33c). Refusals: `invalid`,
 * `noRequest`.
 */
export const dismissRefundRequest = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "dismissRefundRequest", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const reason = readText(data.reason, 200);
    const registrationId = typeof data.registrationId === "string" ? data.registrationId : "";
    const problems = [...(reason ? [] : ["reason"]), ...(registrationId ? [] : ["registrationId"])];
    if (problems.length) throw invalid(problems);
    const {eventRef} = await refundCall(uid, data, "money.refund");
    return db().runTransaction(async (tx) => {
      const read = await readMoneyContext(tx, eventRef, registrationId);
      if (!read) throw refuse("not-found", "notFound", "We couldn't find this registration.");
      const request = read.ctx.money?.refundRequest as Data | undefined;
      if (requestStateOf(request) !== "open") {
        throw refuse("failed-precondition", "noRequest", "There's no refund request to dismiss.");
      }
      const state = writeMoney(tx, read.ctx, {refundRequest: closed(request!, "dismissed", uid!, reason as string)});
      tx.set(read.ctx.regRef.collection("changes").doc(), {
        at: FieldValue.serverTimestamp(), by: uid, action: "refundRequestDismissed",
      });
      return {status: state?.status ?? null};
    });
  });
});

/** One row of the Refund due list. */
export function refundDueRow(registrationId: string, reg: Data, money: Data, groupName: string): Data {
  const request = money.refundRequest as Data | undefined;
  return {
    registrationId,
    groupId: typeof reg.groupId === "string" ? reg.groupId : null,
    groupName,
    registrationStatus: String(reg.status ?? ""),
    cancelReason: typeof reg.cancelReason === "string" ? reg.cancelReason : null,
    refundDue: num(money.refundDue),
    feePaid: num(money.paid) - num(money.refunded),
    donationReceived: num(money.donation?.received),
    request: request ? {
      amount: num(request.amount), suggested: String(request.suggested ?? "policy"), percent: num(request.percent),
      at: num(request.at), status: String(request.status ?? "open"),
    } : null,
  };
}

/**
 * getRefundsDue — money.read lists every registration owing a refund or
 * with an open request (Req 33c, 35), largest first: group, status, Refund
 * due, fee and donation paid, and the request. At most 500.
 */
export const getRefundsDue = onCall({timeoutSeconds: 60}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "getRefundsDue", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const {eventRef, event} = await refundCall(uid, data, "money.read");
    const regs = await eventRef.collection("registrations").where("refundOwed", "==", true).limit(500).get();
    const moneyDocs = regs.empty ? [] : await db().getAll(...regs.docs.map((d) => moneyDoc(d.ref)));
    const groupIds = [...new Set(regs.docs.map((d) => d.data().groupId).filter((g): g is string => typeof g === "string" && g !== ""))];
    const groups = groupIds.length ? await db().getAll(...groupIds.map((g) => eventRef.collection("groups").doc(g))) : [];
    const names = new Map(groups.map((g) => [g.id, String(g.data()?.name ?? "")]));
    const rows = regs.docs.map((d, i) => refundDueRow(d.id, d.data(), moneyDocs[i]?.data() ?? {},
      names.get(String(d.data().groupId)) ?? ""))
      .filter((r) => r.refundDue > 0 || r.request?.status === "open")
      .sort((a, b) => b.refundDue - a.refundDue || String(a.groupName).localeCompare(String(b.groupName)));
    return {
      currency: typeof event.currency === "string" ? event.currency : "USD",
      cancelled: event.cancelled ? {at: num(event.cancelled.at)} : null,
      total: rows.reduce((s, r) => s + r.refundDue, 0),
      rows,
    };
  });
});
