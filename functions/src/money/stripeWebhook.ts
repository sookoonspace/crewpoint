/**
 * stripeWebhook — Stripe's Connect events (Spec #321 Technical Decision 4;
 * #329). Each request's signature is checked with the webhook secret
 * (bad or missing ones are refused with 400). An event is ignored (200)
 * when it is not tagged with this project, names an event CrewPoint does
 * not have, or is for an account the event no longer uses. Each event
 * that changes anything is recorded in top-level `providerEvents/{id}` in
 * the same transaction as its effect, so a repeat changes nothing; an
 * event older than the last one applied is recorded and skipped.
 *
 * Handled now: `account.updated` (the account's status),
 * `account.application.deauthorized` (the organizer removed CrewPoint in
 * Stripe), and `checkout.session.completed` and `.expired` (card payments,
 * #330, `money/checkout.ts`). Refunds and disputes join with #333 and #334.
 */
import {onRequest} from "firebase-functions/v2/https";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {logger} from "firebase-functions";
import {STRIPE_WEBHOOK_SECRET, verifyStripeSignature, webhookSecret} from "./gateway";
import {alertStripeNotReady, moneyAccountRef, projectTag, statusOf, writeAccountStatus} from "./stripeAccount";
import {applyCheckoutEvent} from "./checkout";

const db = () => getFirestore();
type Data = Record<string, unknown>;

export interface StripeEvent {
  id: string;
  type: string;
  /** Seconds since the epoch. */
  created: number;
  /** The connected account the event happened on. */
  account?: string;
  data: {object: Data};
}

export interface WebhookOutcome {
  status: number;
  /** What happened, for logs and tests. */
  result: "badSignature" | "badPayload" | "ignored" | "duplicate" | "stale" | "applied";
}

export const providerEventRef = (id: string) => db().collection("providerEvents").doc(id);

/** Finds the event whose account is [accountId] (for events without our metadata). */
async function eventForAccount(accountId: string) {
  const found = await db().collectionGroup("moneyAccount").where("accountId", "==", accountId).limit(1).get();
  return found.docs[0]?.ref.parent.parent ?? null;
}

/** Applies a verified account event; see the module comment. */
async function applyAccountEvent(event: StripeEvent): Promise<WebhookOutcome> {
  const object = event.data.object;
  const accountId = event.type === "account.updated" ? String(object.id ?? "") : String(event.account ?? "");
  if (!accountId) return {status: 200, result: "ignored"};
  let eventRef: FirebaseFirestore.DocumentReference | null;
  if (event.type === "account.updated") {
    const metadata = (object.metadata ?? {}) as Record<string, string>;
    if (metadata.project !== projectTag() || !metadata.eventId) return {status: 200, result: "ignored"};
    eventRef = db().collection("events").doc(metadata.eventId);
  } else {
    eventRef = await eventForAccount(accountId);
    if (!eventRef) return {status: 200, result: "ignored"};
  }
  const outcome = await db().runTransaction(async (tx) => {
    const [seen, eventDoc, account] = await Promise.all([
      tx.get(providerEventRef(event.id)), tx.get(eventRef!), tx.get(moneyAccountRef(eventRef!)),
    ]);
    if (seen.exists) return {result: "duplicate" as const, lostReady: false};
    if (!eventDoc.exists) return {result: "ignored" as const, lostReady: false};
    const before = account.data();
    // Only the account the event uses now; one disconnected stays so.
    if (before?.accountId !== accountId) return {result: "ignored" as const, lostReady: false};
    const record = (result: string) => tx.set(providerEventRef(event.id), {
      type: event.type, eventId: eventRef!.id, account: accountId, created: event.created, result,
      at: FieldValue.serverTimestamp(),
    });
    if (typeof before.lastEventAt === "number" && event.created < before.lastEventAt) {
      record("stale");
      return {result: "stale" as const, lostReady: false};
    }
    const lostReady = writeAccountStatus(tx, {
      eventRef: eventRef!, event: eventDoc.data()!, before, by: "stripe",
      change: event.type === "account.updated" ?
        {status: statusOf({chargesEnabled: object.charges_enabled === true,
          detailsSubmitted: object.details_submitted === true}), lastEventAt: event.created} :
        {status: "notConnected", accountId: null, previousAccountId: accountId, lastEventAt: event.created,
          disconnectedBy: "stripe", disconnectedAt: FieldValue.serverTimestamp()},
    });
    record("applied");
    return {result: "applied" as const, lostReady};
  });
  if (outcome.lostReady) await alertStripeNotReady(eventRef);
  return {status: 200, result: outcome.result};
}

/** A card payment page finished or expired; see `money/checkout.ts`. */
async function checkoutEvent(event: StripeEvent): Promise<WebhookOutcome> {
  const result = await applyCheckoutEvent(event, (tx, eventId, account, outcome) =>
    tx.set(providerEventRef(event.id), {
      type: event.type, eventId, account, created: event.created, result: outcome,
      at: FieldValue.serverTimestamp(),
    }), providerEventRef(event.id));
  return {status: 200, result};
}

const HANDLERS: Record<string, (event: StripeEvent) => Promise<WebhookOutcome>> = {
  "account.updated": applyAccountEvent,
  "account.application.deauthorized": applyAccountEvent,
  "checkout.session.completed": checkoutEvent,
  "checkout.session.expired": checkoutEvent,
};

/** Checks and applies one webhook request; see the module comment. */
export async function handleStripeWebhook(rawBody: string, signature: string | undefined,
  nowSeconds = Math.floor(Date.now() / 1000)): Promise<WebhookOutcome> {
  const secret = webhookSecret();
  if (!secret || !verifyStripeSignature(rawBody, signature, secret, nowSeconds)) {
    return {status: 400, result: "badSignature"};
  }
  let event: StripeEvent;
  try {
    event = JSON.parse(rawBody) as StripeEvent;
  } catch {
    return {status: 400, result: "badPayload"};
  }
  if (typeof event?.id !== "string" || typeof event.type !== "string" || typeof event.data?.object !== "object") {
    return {status: 400, result: "badPayload"};
  }
  const handler = HANDLERS[event.type];
  return handler ? handler(event) : {status: 200, result: "ignored"};
}

export const stripeWebhook = onRequest({secrets: [STRIPE_WEBHOOK_SECRET], timeoutSeconds: 60}, async (req, res) => {
  if (req.method !== "POST") {
    res.status(405).send("POST only");
    return;
  }
  const raw = req.rawBody ? req.rawBody.toString("utf8") : "";
  const outcome = await handleStripeWebhook(raw, req.get("stripe-signature") ?? undefined);
  if (outcome.result === "badSignature" || outcome.result === "badPayload") {
    logger.warn("stripeWebhook refused", {result: outcome.result});
  }
  res.status(outcome.status).json({result: outcome.result});
});
