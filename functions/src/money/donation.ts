/**
 * Donations (Spec #321 Req 27, 28, 29, 29a, 29b, 30, 48; L4, L13, L40;
 * #331). A registration's donation is `donation` on its money document:
 * `pledged` (everything promised, help with processing fees included),
 * `processingHelp` (the part of the pledge that is help with processing
 * fees, a donation line of its own on receipts) and `received` (moved only
 * by payments, fee first, donation last). The fee never depends on it, nor
 * on the way of paying (L4).
 *
 * - The form sends `donation: {pledged, processingHelp}` (`readDonation`):
 *   `pledged` the family's own choice in cents, `processingHelp` true when
 *   they ticked "Add $X to help cover processing fees", which the server
 *   works out on the fee and the donation (`processingHelpFor`).
 * - `setDonation` (the contact or a linked adult, by slug) sets the
 *   donation still to send (`amount`, 0 removes it) and the help again,
 *   on top of what was received, and expires any open payment page.
 *
 * Amounts are visible only with money.read and to the family itself.
 */
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {logger} from "firebase-functions";
import {withStructuredLogs} from "../utils/logging";
import {eventBySlug} from "../registration/registrationForm";
import {findMyRegistration} from "../registration/myGroups";
import {storedFeeOf} from "./fees";
import {moneyOf} from "./moneyOf";
import {MoneySettings} from "./settings";
import {figuresOf, readMoneyContext, writeMoney} from "./record";
import {moneyState, processingHelpFor} from "./state";
import {closePage} from "./checkout";
import {GatewayRefused, STRIPE_SECRET_KEY, StripeError} from "./gateway";
import {moneyAccountRef} from "./stripeAccount";

const db = () => getFirestore();
type Data = FirebaseFirestore.DocumentData;

/** The largest donation one form or change takes: $100,000. */
export const MAX_DONATION = 10_000_000;
/** Statuses whose fee is owed, so the family may pay or change what it gives. */
const OWING = new Set(["submitted", "pending"]);

const num = (v: unknown): number => (typeof v === "number" && Number.isFinite(v) ? v : 0);
const refuse = (code: "failed-precondition" | "invalid-argument" | "permission-denied", reason: string,
  message: string) => new HttpsError(code, message, {reason});

/** Whether help with processing fees may be offered: on, and cards taken. */
export const helpOffered = (money: MoneySettings): boolean => money.processingHelp && money.methods.card.on;

/**
 * The form's `donation` checked against the event's [money] settings and
 * the group's [feeTotal]: `{pledged, processingHelp}` to store, or null for
 * none. Refuses `invalid` (with `problems: ["donation"]`).
 */
export function readDonation(raw: unknown, money: MoneySettings, feeTotal: number):
  {pledged: number; processingHelp: number} | null {
  if (raw === undefined || raw === null) return null;
  const bad = () => new HttpsError("invalid-argument", "The donation needs checking.",
    {reason: "invalid", problems: ["donation"]});
  if (typeof raw !== "object" || Array.isArray(raw)) throw bad();
  const d = raw as Data;
  const chosen = d.pledged ?? 0;
  if (typeof chosen !== "number" || !Number.isInteger(chosen) || chosen < 0 || chosen > MAX_DONATION) throw bad();
  if (d.processingHelp !== undefined && typeof d.processingHelp !== "boolean") throw bad();
  if (chosen > 0 && !money.donation.on) throw bad();
  const help = d.processingHelp === true;
  if (help && !helpOffered(money)) throw bad();
  const processingHelp = help ? processingHelpFor(feeTotal + chosen) : 0;
  if (chosen === 0 && processingHelp === 0) return null;
  return {pledged: chosen + processingHelp, processingHelp};
}

/**
 * setDonation — the caller's registration gives [amount] cents more than
 * it has already sent (0 removes what is still to send), with help with
 * processing fees worked out again when `processingHelp` is true. Expires
 * an open payment page first. Returns `{amountToPay}`. Refusals:
 * `invalid`, `notRegistered`, `wrongStatus`, `notPriced`, `donationOff`,
 * `paymentProcessing` (a page already paid), `stripeUnavailable`.
 */
export const setDonation = onCall({timeoutSeconds: 60, secrets: [STRIPE_SECRET_KEY]}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "setDonation", uid, args: {slug: data.slug}}, async () => {
    const amount = data.amount;
    if (typeof amount !== "number" || !Number.isInteger(amount) || amount < 0 || amount > MAX_DONATION ||
        (data.processingHelp !== undefined && typeof data.processingHelp !== "boolean")) {
      throw refuse("invalid-argument", "invalid", "Choose an amount.");
    }
    const {ref: eventRef} = await eventBySlug(data.slug);

    /** Checks the registration and works the new donation out, in [tx]. */
    const plan = async (tx: FirebaseFirestore.Transaction) => {
      const [eventDoc, found] = await Promise.all([tx.get(eventRef), findMyRegistration(tx, eventRef, uid)]);
      const read = found ? await readMoneyContext(tx, eventRef, found.id) : null;
      if (!found || !read) throw refuse("permission-denied", "notRegistered", "You don't have a registration here.");
      if (!OWING.has(read.ctx.registrationStatus)) {
        throw refuse("failed-precondition", "wrongStatus", "This registration can't take a donation now.");
      }
      const fee = storedFeeOf(read.ctx.money);
      const figures = fee ? figuresOf(read.ctx.money, read.ctx.registrationStatus) : null;
      if (!fee || !figures) throw refuse("failed-precondition", "notPriced", "This group has no fee.");
      const money = moneyOf(eventDoc.data() ?? {});
      if (!money.donation.on) throw refuse("failed-precondition", "donationOff", "This event doesn't take donations.");
      if (data.processingHelp === true && !helpOffered(money)) {
        throw refuse("invalid-argument", "invalid", "Help with processing fees isn't offered.");
      }
      const balanceDue = Math.max(0, moneyState(figures).balanceDue);
      const processingHelp = data.processingHelp === true ? processingHelpFor(balanceDue + amount) : 0;
      const received = figures.donationReceived;
      return {read, received, donation: {pledged: received + amount + processingHelp, processingHelp, received}};
    };

    // An open page charges the old amount: it is closed first (Req 29b, 18).
    const first = await db().runTransaction(plan);
    const open = (first.read.ctx.money?.checkout ?? null) as Data | null;
    if (open && typeof open.sessionId === "string") {
      try {
        const account = await moneyAccountRef(eventRef).get();
        const accountId = (await eventRef.collection("checkouts").doc(open.sessionId).get()).data()?.accountId ??
          account.data()?.accountId;
        await closePage(eventRef, open, String(accountId));
      } catch (e) {
        if (e instanceof HttpsError) throw e;
        if (e instanceof GatewayRefused || e instanceof StripeError) {
          logger.error("setDonation: Stripe refused to close the page", {error: (e as Error).message});
          throw refuse("failed-precondition", "stripeUnavailable", "We couldn't change the donation just now.");
        }
        throw e;
      }
    }

    return db().runTransaction(async (tx) => {
      const {read, donation} = await plan(tx);
      const now = FieldValue.serverTimestamp();
      const state = writeMoney(tx, read.ctx, {
        donation,
        ...(read.ctx.money?.checkout ? {checkout: FieldValue.delete()} : {}),
      });
      // Logged without amounts: the change log is read beyond money.read.
      tx.set(read.ctx.regRef.collection("changes").doc(), {at: now, by: uid, action: "donationChanged"});
      return {amountToPay: num(state?.amountToPay)};
    });
  });
});
