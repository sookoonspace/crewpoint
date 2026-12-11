/**
 * Card payments (Spec #321 Req 16, 17, 18, 19, 29a; Technical Decisions 1,
 * 3, 4; L9, L11, L39; #330), through hosted Stripe Checkout on the event's
 * own Stripe account (direct charges, no application fee).
 *
 * - `startCheckout` (the contact or a linked adult, by the event's link
 *   name) opens a payment page for the Amount to pay, or another amount at
 *   or above the event's minimum when part payments are on (the whole
 *   remainder always allowed). The open page is kept as `checkout` on the
 *   registration's money document (`sessionId`, `amount`, `itemsHash`,
 *   `url`, `openedAt`, `expiresAt`) and in `checkouts/{sessionId}` (no
 *   client access). It is reused only while its amount and items are
 *   unchanged and not about to expire; otherwise it is expired at Stripe
 *   and replaced. Stripe's idempotency key is the registration, the page
 *   count, the amount and the items, so taps at the same moment get the
 *   same page from Stripe and one is kept.
 * - The webhook's `checkout.session.completed`, when the payment was made,
 *   records one ledger payment (method card, fee first, donation last)
 *   keyed by the page, so repeated taps and repeated or redelivered events
 *   record it once (C-18). `checkout.session.expired` only closes the page:
 *   a declined or abandoned payment records and sends nothing (C-17).
 *
 * A page lasts just under Stripe's 24-hour limit; holds (#335) shorten it.
 */
import {createHash} from "crypto";
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {logger} from "firebase-functions";
import {withStructuredLogs} from "../utils/logging";
import {clock} from "../utils/clock";
import {hostingDomain} from "../account/signInLink";
import {eventBySlug} from "../registration/registrationForm";
import {findMyRegistration} from "../registration/myGroups";
import {contactEmail} from "../registration/contact";
import {resolveLabel} from "../notifications/labels";
import {moneyDoc, storedFeeOf} from "./fees";
import {moneyOf} from "./moneyOf";
import {hasPrices} from "./settings";
import {figuresOf, ledgerRef, readMoneyContext, writeMoney} from "./record";
import {allocatePayment, moneyState} from "./state";
import {GatewayRefused, paymentGateway, STRIPE_SECRET_KEY, StripeError} from "./gateway";
import {moneyAccountRef, projectTag} from "./stripeAccount";

const db = () => getFirestore();
type Ref = FirebaseFirestore.DocumentReference;
type Data = FirebaseFirestore.DocumentData;

/** How long a payment page stays open: just under Stripe's 24-hour limit. */
export const CHECKOUT_SECONDS = 24 * 3600 - 300;
/** A page expiring sooner than this is replaced rather than reused. */
const REUSE_MARGIN_MS = 10 * 60_000;
/** Statuses whose fee is owed, so a family may pay it. */
const OWING = new Set(["submitted", "pending"]);

export const checkoutsOf = (eventRef: Ref) => eventRef.collection("checkouts");

const num = (v: unknown): number => (typeof v === "number" && Number.isFinite(v) ? v : 0);
const refuse = (code: "failed-precondition" | "invalid-argument" | "permission-denied", reason: string,
  message: string, extra: Data = {}) => new HttpsError(code, message, {reason, ...extra});

/**
 * Why [amount] cannot be paid now (Req 17), or null: none means the Amount
 * to pay; otherwise a whole number of cents above 0, at most the Amount to
 * pay, and below it only with part payments on and at least the minimum.
 */
export function checkoutAmountProblem(amount: unknown, amountToPay: number,
  partPayments: {on: boolean; minimum: number}): "invalid" | "tooMuch" | "partsOff" | "belowMinimum" | null {
  if (amount === null || amount === undefined) return null;
  if (typeof amount !== "number" || !Number.isInteger(amount) || amount <= 0) return "invalid";
  if (amount > amountToPay) return "tooMuch";
  if (amount === amountToPay) return null;
  if (!partPayments.on) return "partsOff";
  return amount < partPayments.minimum ? "belowMinimum" : null;
}

/** What a page charges for, so a change (people, fee, donation) replaces it. */
function itemsHashOf(money: Data, split: {feePart: number; donationPart: number}): string {
  const fee = storedFeeOf(money);
  const items = {
    fee: fee ? {total: fee.total, lines: fee.lines.map((l) => [l.personId, l.amount]), addOns: fee.addOns} : null,
    donationPledged: num(money.donation?.pledged),
    split,
  };
  return createHash("sha256").update(JSON.stringify(items)).digest("hex").slice(0, 16);
}

/** Where Stripe sends the family back: My registration on web, the server's page on phones. */
function returnUrls(slug: string, returnTo: "web" | "app") {
  const host = `https://${hostingDomain()}`;
  return returnTo === "web" ?
    {successUrl: `${host}/e/${slug}/registration?checkout=done`, cancelUrl: `${host}/e/${slug}/registration`} :
    {successUrl: `${host}/checkout-return.html?status=done`, cancelUrl: `${host}/checkout-return.html?status=cancelled`};
}

/**
 * startCheckout — opens (or reopens) a card payment page for the caller's
 * registration: `slug`, optional `amount` (cents), `returnTo` (`web` or
 * `app`). Returns `{url, amount}`. Refusals: `invalid`, `notRegistered`,
 * `wrongStatus`, `notPriced`, `cardUnavailable`, `nothingDue`, `tooMuch`,
 * `partsOff`, `belowMinimum` (with `minimum`), `paymentProcessing` (a page
 * already paid whose payment is still being recorded), `stripeUnavailable`.
 */
export const startCheckout = onCall({timeoutSeconds: 60, secrets: [STRIPE_SECRET_KEY]}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "startCheckout", uid, args: {slug: data.slug, amount: data.amount}}, async () => {
    if (data.returnTo !== "web" && data.returnTo !== "app") {
      throw refuse("invalid-argument", "invalid", "returnTo must be web or app.");
    }
    const {ref: eventRef, slug} = await eventBySlug(data.slug);
    const now = clock.now();

    // What to charge, read together.
    const plan = await db().runTransaction(async (tx) => {
      const [eventDoc, account, found] = await Promise.all([
        tx.get(eventRef), tx.get(moneyAccountRef(eventRef)), findMyRegistration(tx, eventRef, uid),
      ]);
      if (!found) throw refuse("permission-denied", "notRegistered", "You don't have a registration here.");
      const read = await readMoneyContext(tx, eventRef, found.id);
      if (!read) throw refuse("permission-denied", "notRegistered", "You don't have a registration here.");
      const event = eventDoc.data() ?? {};
      if (!OWING.has(read.ctx.registrationStatus)) {
        throw refuse("failed-precondition", "wrongStatus", "This group doesn't owe its fee.",
          {status: read.ctx.registrationStatus});
      }
      const figures = storedFeeOf(read.ctx.money) ? figuresOf(read.ctx.money, read.ctx.registrationStatus) : null;
      if (!figures) throw refuse("failed-precondition", "notPriced", "This group has no fee.");
      const settings = moneyOf(event);
      const accountData = account.data();
      if (!settings.methods.card.on || accountData?.status !== "ready" || typeof accountData.accountId !== "string") {
        throw refuse("failed-precondition", "cardUnavailable", "Card payments aren't available right now.");
      }
      const state = moneyState(figures);
      if (state.amountToPay <= 0) throw refuse("failed-precondition", "nothingDue", "Nothing is due now.");
      const problem = checkoutAmountProblem(data.amount, state.amountToPay, settings.partPayments);
      if (problem) {
        throw refuse("invalid-argument", problem, "Choose another amount.",
          {minimum: settings.partPayments.minimum, amountToPay: state.amountToPay});
      }
      const amount = typeof data.amount === "number" ? data.amount : state.amountToPay;
      const split = allocatePayment(amount, {
        balanceDue: state.balanceDue, donationOwed: figures.donationPledged - figures.donationReceived,
      });
      return {
        event, accountId: accountData.accountId as string, registration: read.registration,
        registrationId: found.id, money: read.ctx.money!, amount, split,
        itemsHash: itemsHashOf(read.ctx.money!, split),
      };
    });

    const open = (plan.money.checkout ?? null) as Data | null;
    if (open && open.amount === plan.amount && open.itemsHash === plan.itemsHash &&
        num(open.expiresAt) > now + REUSE_MARGIN_MS && typeof open.url === "string") {
      return {url: open.url, amount: plan.amount};
    }
    const gateway = paymentGateway();
    try {
      // The page it replaces is closed first; a paid one means a payment is on its way.
      if (open && typeof open.sessionId === "string") await closePage(eventRef, open, plan.accountId);

      const count = num(plan.money.checkoutCount);
      const title = String(plan.event.title ?? "");
      const labels = plan.event.labels as Record<string, unknown> | undefined;
      const lines = [
        ...(plan.split.feePart > 0 ? [{name: `${title}: ${resolveLabel(labels, "fee", "one")}`, amount: plan.split.feePart}] : []),
        ...(plan.split.donationPart > 0 ? [{name: `${title}: donation`, amount: plan.split.donationPart}] : []),
      ];
      const expiresAt = Math.floor(now / 1000) + CHECKOUT_SECONDS;
      const session = await gateway.createCheckoutSession({
        accountId: plan.accountId,
        currency: typeof plan.event.currency === "string" ? plan.event.currency : "USD",
        lines,
        metadata: {eventId: eventRef.id, registrationId: plan.registrationId, project: projectTag()},
        ...returnUrls(slug, data.returnTo),
        expiresAt,
        idempotencyKey: `checkout-${projectTag()}-${plan.registrationId}-${count}-${plan.amount}-${plan.itemsHash}`,
        customerEmail: await contactEmail(eventRef, plan.registration, plan.registrationId),
      });
      if (!session.url) throw new Error("Stripe returned a page without an address");

      // Keep it, unless a tap at the same moment already did.
      const replaced = await db().runTransaction(async (tx) => {
        const ref = moneyDoc(eventRef.collection("registrations").doc(plan.registrationId));
        const current = (await tx.get(ref)).data()?.checkout as Data | undefined;
        if (current?.sessionId === session.id) return null;
        const page = {
          sessionId: session.id, amount: plan.amount, itemsHash: plan.itemsHash, url: session.url,
          openedAt: now, expiresAt: expiresAt * 1000,
        };
        tx.update(ref, {checkout: page, checkoutCount: FieldValue.increment(1)});
        tx.set(checkoutsOf(eventRef).doc(session.id), {
          ...page, registrationId: plan.registrationId, accountId: plan.accountId, ...plan.split,
          status: "open", createdBy: uid, createdAt: FieldValue.serverTimestamp(),
        });
        return current?.sessionId && current.sessionId !== open?.sessionId ? current : null;
      });
      // Lost a race with a different page: close the other one.
      if (replaced) await closePage(eventRef, replaced, plan.accountId).catch((e) => logger.warn(
        "startCheckout: could not close a page replaced at the same moment", {error: String(e)}));
      return {url: session.url, amount: plan.amount};
    } catch (e) {
      if (e instanceof HttpsError) throw e;
      if (e instanceof GatewayRefused || e instanceof StripeError) {
        logger.error("startCheckout: Stripe refused", {error: (e as Error).message});
        throw refuse("failed-precondition", "stripeUnavailable", "We couldn't open the payment page.");
      }
      throw e;
    }
  });
});

/**
 * Expires [page] at Stripe and marks it closed. A page Stripe says is
 * already paid refuses with `paymentProcessing`: its payment is on its way.
 */
export async function closePage(eventRef: Ref, page: Data, accountId: string): Promise<void> {
  const gateway = paymentGateway();
  try {
    await gateway.expireCheckoutSession(accountId, page.sessionId);
  } catch (e) {
    if (!(e instanceof StripeError) || !e.refused) throw e;
    const session = await gateway.retrieveCheckoutSession(accountId, page.sessionId);
    if (session.status === "complete") {
      throw refuse("failed-precondition", "paymentProcessing",
        "A payment is still finishing. Try again in a few minutes.");
    }
  }
  await checkoutsOf(eventRef).doc(page.sessionId).set({status: "expired", closedAt: FieldValue.serverTimestamp()},
    {merge: true});
}

/** The figures of [money] as a payment finds them, with nothing recorded yet. */
const EMPTY = {fee: 0, noFee: false, paid: 0, refunded: 0, pending: 0, donationPledged: 0, donationReceived: 0,
  disputeOpen: false, cancelled: false};

/**
 * Applies a verified `checkout.session.completed` or `.expired` event; see
 * the module comment. `record` writes `providerEvents/{id}` in the same
 * transaction. Returns what happened.
 */
export async function applyCheckoutEvent(event: {
  id: string; type: string; created: number; account?: string; data: {object: Data};
}, recordEvent: (tx: FirebaseFirestore.Transaction, eventId: string, account: string, result: string) => void,
seenRef: Ref): Promise<"ignored" | "duplicate" | "applied"> {
  const session = event.data.object;
  const metadata = (session.metadata ?? {}) as Record<string, string>;
  const sessionId = String(session.id ?? "");
  if (metadata.project !== projectTag() || !metadata.eventId || !metadata.registrationId || !sessionId) {
    return "ignored";
  }
  const completed = event.type === "checkout.session.completed";
  if (completed && session.payment_status !== "paid") return "ignored";
  const eventRef = db().collection("events").doc(metadata.eventId);
  return db().runTransaction(async (tx) => {
    const [seen, page] = await Promise.all([tx.get(seenRef), tx.get(checkoutsOf(eventRef).doc(sessionId))]);
    if (seen.exists) return "duplicate";
    const c = page.data();
    // Only pages CrewPoint opened, on the account it opened them on.
    if (!c || c.accountId !== event.account || c.registrationId !== metadata.registrationId) return "ignored";
    const regRef = eventRef.collection("registrations").doc(c.registrationId);

    if (!completed) {
      const money = await tx.get(moneyDoc(regRef));
      if (c.status === "open") tx.update(page.ref, {status: "expired", closedAt: FieldValue.serverTimestamp()});
      if (money.data()?.checkout?.sessionId === sessionId) tx.update(money.ref, {checkout: FieldValue.delete()});
      recordEvent(tx, eventRef.id, String(event.account), "applied");
      return "applied";
    }

    const key = `checkout:${sessionId}`;
    const [entry, read] = await Promise.all([
      tx.get(ledgerRef(eventRef, key)), readMoneyContext(tx, eventRef, c.registrationId),
    ]);
    if (entry.exists) {
      recordEvent(tx, eventRef.id, String(event.account), "duplicate");
      return "duplicate";
    }
    if (!read) return "ignored";
    const figures = figuresOf(read.ctx.money, read.ctx.registrationStatus) ?? EMPTY;
    const state = moneyState(figures);
    const amount = num(session.amount_total);
    const split = allocatePayment(amount, {
      balanceDue: state.balanceDue, donationOwed: figures.donationPledged - figures.donationReceived,
    });
    const donation = (read.ctx.money?.donation ?? {}) as Data;
    const intent = typeof session.payment_intent === "string" ? session.payment_intent : null;
    writeMoney(tx, read.ctx, {
      paid: figures.paid + split.feePart,
      ...(split.donationPart ? {donation: {...donation, received: figures.donationReceived + split.donationPart}} : {}),
      ...(read.ctx.money?.checkout?.sessionId === sessionId ? {checkout: FieldValue.delete()} : {}),
    }, [{
      kind: "payment", method: "card", amount, ...split, reference: intent, reason: null,
      by: String(c.createdBy ?? "stripe"), idempotencyKey: key,
      extra: {checkoutSessionId: sessionId, paymentIntentId: intent},
    }]);
    const now = FieldValue.serverTimestamp();
    tx.update(page.ref, {status: "completed", paidAt: now, paymentIntentId: intent});
    tx.set(regRef.collection("changes").doc(), {at: now, by: String(c.createdBy ?? "stripe"),
      action: "paymentReceived", method: "card"});
    recordEvent(tx, eventRef.id, String(event.account), "applied");
    return "applied";
  });
}

/**
 * The open payment page for My registration (Req 16: "Payment
 * processing…"), or null when none is open.
 */
export function openCheckoutOf(money: Data | undefined, now: number) {
  const c = money?.checkout;
  if (!c || num(c.expiresAt) <= now) return null;
  return {amount: num(c.amount), openedAt: num(c.openedAt), expiresAt: num(c.expiresAt)};
}

/** Whether the event offers card at all, Ready or not (Req 16a). */
export const cardOffered = (event: Data): boolean => {
  const money = moneyOf(event);
  return hasPrices(money) && money.methods.card.on;
};

/**
 * The confirmation email for a registration (Req 16): with a Pay button to
 * My registration when card is open and something is due, else the plain one.
 */
export async function confirmationTemplate(eventRef: Ref, registrationId: string, known?: Data):
  Promise<"registrationConfirmation" | "registrationConfirmationPay"> {
  const event = known ?? (await eventRef.get()).data() ?? {};
  if (!cardOffered(event)) return "registrationConfirmation";
  const [account, money] = await Promise.all([
    moneyAccountRef(eventRef).get(),
    moneyDoc(eventRef.collection("registrations").doc(registrationId)).get(),
  ]);
  return account.data()?.status === "ready" && num(money.data()?.amountToPay) > 0 ?
    "registrationConfirmationPay" : "registrationConfirmation";
}
