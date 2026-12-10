/**
 * The event's Stripe account (Spec #321 Req 5, 6; Technical Decisions 1,
 * 4, 5; #329). Only the Owner (`event.transfer`, which no other role
 * holds) connects or disconnects it, through Stripe's onboarding link.
 *
 * `events/{id}/moneyAccount/current` (read with money.read, written only
 * by the server): `accountId`, `status` (`notConnected`, `pending` while
 * Stripe verifies, `ready` once charges are enabled), who connected it and
 * when, and `lastEventAt` (the newest `account.updated` applied, so an
 * older one arriving late changes nothing). Losing Ready turns "Payment
 * needed to confirm" off and alerts the Owner and Finance (Req 25b).
 *
 * Disconnect makes CrewPoint stop using the account; it does not delete
 * or change the organizer's Stripe account, which stays theirs (Standard).
 */
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {getAuth} from "firebase-admin/auth";
import {withStructuredLogs} from "../utils/logging";
import {holdersOf, requirePermission} from "../events/members";
import {hostingDomain} from "../account/signInLink";
import {enqueueEmail, normaliseEmail} from "../mail/outbox";
import {logger} from "firebase-functions";
import {
  ConnectedAccount, GatewayRefused, paymentGateway, STRIPE_COUNTRIES, STRIPE_SECRET_KEY, StripeError,
} from "./gateway";
import {moneyCurrencySupported} from "./settings";

const db = () => getFirestore();
type Ref = FirebaseFirestore.DocumentReference;
type Data = FirebaseFirestore.DocumentData;

export type AccountStatus = "notConnected" | "pending" | "ready";

/** The Firebase project, the tag on everything CrewPoint makes in Stripe. */
export const projectTag = (): string => process.env.GCLOUD_PROJECT ?? "";

export const moneyAccountRef = (eventRef: Ref): Ref => eventRef.collection("moneyAccount").doc("current");

/** Ready once Stripe takes charges on the account. */
export function statusOf(account: Pick<ConnectedAccount, "chargesEnabled" | "detailsSubmitted">): AccountStatus {
  return account.chargesEnabled && account.detailsSubmitted ? "ready" : "pending";
}

/**
 * Writes [status] to the account document in [tx]; when Ready is lost,
 * also turns "Payment needed to confirm" off (logged). Returns whether
 * Ready was lost, so the caller alerts after the transaction.
 */
export function writeAccountStatus(tx: FirebaseFirestore.Transaction, {eventRef, event, before, change, by}: {
  eventRef: Ref;
  event: Data;
  before: Data | undefined;
  change: Data & {status: AccountStatus};
  by: string;
}): boolean {
  const now = FieldValue.serverTimestamp();
  tx.set(moneyAccountRef(eventRef), {...change, updatedAt: now}, {merge: true});
  const lostReady = before?.status === "ready" && change.status !== "ready";
  if (lostReady && event.settings?.money?.paymentToConfirm === true) {
    tx.update(eventRef, {"settings.money.paymentToConfirm": false, "updatedAt": now});
    tx.set(eventRef.collection("settingsLog").doc(), {
      setting: "money", action: "paymentToConfirmOff", reason: "stripeNotReady",
      changedBy: by, changedAt: now,
    });
  }
  return lostReady;
}

/** Emails (and pushes) the Owner and Finance that card payments stopped. */
export async function alertStripeNotReady(eventRef: Ref): Promise<void> {
  const event = (await eventRef.get()).data() ?? {};
  const uids = [...new Set([
    ...await holdersOf(eventRef, "event.transfer"),
    ...await holdersOf(eventRef, "money.record"),
  ])];
  const link = `https://${hostingDomain()}/dashboard/event/${eventRef.id}/settings/money`;
  for (const uid of uids) {
    let to: string | null = null;
    try {
      to = normaliseEmail((await getAuth().getUser(uid)).email);
    } catch {
      to = null;
    }
    if (!to) continue;
    await enqueueEmail(db(), {
      to, uid, eventId: eventRef.id, template: "stripeNotReady", push: true, deepLink: link,
      data: {eventTitle: String(event.title ?? ""), link},
    });
  }
}

const OWNER_ONLY = "Only the Owner can connect or disconnect the event's Stripe account.";

async function ownerCall(uid: string | undefined, data: Data) {
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const eventId = typeof data.eventId === "string" ? data.eventId : "";
  if (!eventId) throw new HttpsError("invalid-argument", "eventId is required.");
  const eventRef = db().collection("events").doc(eventId);
  const event = await eventRef.get();
  if (!event.exists) throw new HttpsError("not-found", "We couldn't find this event.");
  await requirePermission(null, eventRef, event.data()!, uid, "event.transfer", OWNER_ONLY);
  return {eventRef, event: event.data()!};
}

const unavailable = () => new HttpsError("failed-precondition", "Stripe isn't available here.",
  {reason: "stripeUnavailable"});

/**
 * startStripeOnboarding — the Owner connects the event's Stripe account
 * (Req 5): a Standard account tagged with the event and this project is
 * made the first time, then Stripe's onboarding page is returned (`url`),
 * returning to Fees and payments. An account already Ready returns
 * `url: null`. A new account needs `country` (`US`, `CA`, `GB`; owner
 * decision Dec 10, 2026: the Owner picks it, as Stripe can never change it),
 * kept on the account document. Refusals: `currencyUnsupported`,
 * `countryRequired`, `stripeUnavailable`.
 */
export const startStripeOnboarding = onCall({timeoutSeconds: 60, secrets: [STRIPE_SECRET_KEY]}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "startStripeOnboarding", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const {eventRef, event} = await ownerCall(uid, data);
    if (!moneyCurrencySupported(event.currency)) {
      throw new HttpsError("failed-precondition", "Card payments aren't available in this currency.",
        {reason: "currencyUnsupported"});
    }
    const gateway = paymentGateway();
    const saved = (await moneyAccountRef(eventRef).get()).data();
    const existing = typeof saved?.accountId === "string" && saved.accountId ? saved.accountId : null;
    // Stripe replays an idempotency key's first answer for 24 hours, a
    // refusal included, so after a refusal (nothing made) the next try
    // takes a new key; any other failure keeps it, in case one was made.
    const refusals = typeof saved?.createRefusals === "number" ? saved.createRefusals : 0;
    // A new account needs the Owner's country, which Stripe can never change.
    const country = STRIPE_COUNTRIES.find((c) => c === data.country);
    if (!existing && !country) {
      throw new HttpsError("invalid-argument", "Choose the country of the event's Stripe account.",
        {reason: "countryRequired"});
    }
    let account: ConnectedAccount;
    try {
      account = existing ?
        await gateway.retrieveAccount(existing) :
        await gateway.createAccount({
          metadata: {eventId: eventRef.id, project: projectTag()},
          idempotencyKey: `account-${projectTag()}-${eventRef.id}-${refusals}`,
          country: country!,
        });
    } catch (e) {
      if (e instanceof GatewayRefused) throw unavailable();
      if (!existing && e instanceof StripeError && e.refused) {
        await moneyAccountRef(eventRef).set({
          status: saved?.status ?? "notConnected", createRefusals: FieldValue.increment(1),
        }, {merge: true});
        logger.error("Stripe refused to make the event's account", {eventId: eventRef.id, error: e.message});
        throw unavailable();
      }
      throw e;
    }
    const status = statusOf(account);
    const lostReady = await db().runTransaction(async (tx) => {
      const [current, latest] = await Promise.all([tx.get(moneyAccountRef(eventRef)), tx.get(eventRef)]);
      const before = current.data();
      // Someone else connected a different account meanwhile: keep theirs.
      if (before?.accountId && before.accountId !== account.id) return false;
      return writeAccountStatus(tx, {
        eventRef, event: latest.data() ?? {}, before, by: uid!,
        change: {
          accountId: account.id, status,
          ...(before?.accountId ? {} : {connectedBy: uid, connectedAt: FieldValue.serverTimestamp()}),
          ...(existing ? {} : {country}),
        },
      });
    });
    if (lostReady) await alertStripeNotReady(eventRef);
    if (status === "ready") return {status, url: null};
    const back = `https://${hostingDomain()}/dashboard/event/${eventRef.id}/settings/money`;
    try {
      const link = await gateway.createAccountLink({
        accountId: account.id, refreshUrl: `${back}?stripe=refresh`, returnUrl: `${back}?stripe=return`,
      });
      return {status, url: link.url};
    } catch (e) {
      if (e instanceof GatewayRefused) throw unavailable();
      throw e;
    }
  });
});

/**
 * disconnectStripe — the Owner stops CrewPoint using the event's Stripe
 * account: Not connected again, "Payment needed to confirm" off, the old
 * account kept as `previousAccountId`. Card payments stop; nothing in the
 * organizer's Stripe account changes.
 */
export const disconnectStripe = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "disconnectStripe", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const {eventRef} = await ownerCall(uid, data);
    const lostReady = await db().runTransaction(async (tx) => {
      const [current, latest] = await Promise.all([tx.get(moneyAccountRef(eventRef)), tx.get(eventRef)]);
      const before = current.data();
      if (!before?.accountId) return false;
      return writeAccountStatus(tx, {
        eventRef, event: latest.data() ?? {}, before, by: uid!,
        change: {
          accountId: null, status: "notConnected", previousAccountId: before.accountId,
          disconnectedBy: uid, disconnectedAt: FieldValue.serverTimestamp(),
        },
      });
    });
    if (lostReady) await alertStripeNotReady(eventRef);
    return {status: "notConnected"};
  });
});
