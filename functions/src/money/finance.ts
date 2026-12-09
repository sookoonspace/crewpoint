/**
 * Finance's recording tools (Spec #321 Req 9, 10, 22, 49; Technical
 * Decision 3; #327), each in one transaction through [writeMoney], with an
 * `idempotencyKey` so a retry or a double tap records nothing new:
 *
 * - `recordPayment` (money.record): cash or a check, with its reference
 *   (a check's number is required), split fee first, donation last;
 * - `adjustFee` (money.record): an amount, positive or negative, with a
 *   reason;
 * - `setNoFee` (money.record): the group owes nothing (and is never
 *   reminded), or owes its fee again;
 * - `applyNewPrices` (money.refund): chosen groups priced by today's rules.
 *
 * Each writes a ledger entry and a change log entry without amounts, which
 * `registrations.manage` reads (Req 48). Refusals carry `details.reason`:
 * `invalid` (with `problems`), `notPriced` (no fee stored), `wrongStatus`
 * (a draft or waitlisted group, which owes nothing yet).
 */
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {withStructuredLogs} from "../utils/logging";
import {requirePermission} from "../events/members";
import {Permission} from "../events/permissions";
import {clock} from "../utils/clock";
import {adjustmentsOf, feeAtNewPrices, sameFee, storedFeeOf, StoredFee, withFinance} from "./fees";
import {feePeopleOf} from "./groupFees";
import {moneyOf} from "./moneyOf";
import {figuresOf, LedgerEntry, ledgerRef, MoneyContext, readMoneyContext, writeMoney} from "./record";
import {allocatePayment, moneyState} from "./state";

const db = () => getFirestore();
type Data = Record<string, unknown>;

/** The largest amount one entry may carry: $100,000. */
const MAX_AMOUNT = 10_000_000;
const METHODS = ["cash", "check"] as const;
/** Statuses whose fee is owed, so money may be recorded. */
const OWING = new Set(["submitted", "pending", "added"]);

const invalid = (problems: string[]) =>
  new HttpsError("invalid-argument", "Some details need checking.", {reason: "invalid", problems});

function readKey(data: Data): string {
  const key = typeof data.idempotencyKey === "string" ? data.idempotencyKey.trim() : "";
  if (key.length < 8 || key.length > 128) throw invalid(["idempotencyKey"]);
  return key;
}

/** Optional text up to [max] characters: its value (null when empty), or false when not text or too long. */
function readText(v: unknown, max: number): string | null | false {
  if (v === undefined || v === null) return null;
  if (typeof v !== "string" || v.trim().length > max) return false;
  return v.trim() || null;
}

/** The caller, the event and the permission, or a refusal. */
async function financeCall(uid: string | undefined, data: Data, permission: Permission, message: string) {
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const eventId = typeof data.eventId === "string" ? data.eventId : "";
  if (!eventId) throw new HttpsError("invalid-argument", "eventId is required.");
  const eventRef = db().collection("events").doc(eventId);
  const event = await eventRef.get();
  if (!event.exists) throw new HttpsError("not-found", "We couldn't find this event.");
  await requirePermission(null, eventRef, event.data()!, uid, permission, message);
  return {eventRef, event: event.data()!};
}

/**
 * One registration's money change in a transaction: refuses what cannot
 * change, returns `repeated` for a key already recorded.
 */
async function changeMoney(
  eventRef: FirebaseFirestore.DocumentReference,
  registrationId: string,
  key: string,
  change: (ctx: MoneyContext, stored: StoredFee, people: FirebaseFirestore.QueryDocumentSnapshot[]) =>
    {money: Data; entry: Omit<LedgerEntry, "idempotencyKey">; log: Data} | null
): Promise<{repeated: boolean; changed: boolean; status: string | null}> {
  return db().runTransaction(async (tx) => {
    const existing = await tx.get(ledgerRef(eventRef, key));
    const read = await readMoneyContext(tx, eventRef, registrationId);
    if (!read) throw new HttpsError("not-found", "We couldn't find this registration.");
    if (existing.exists) {
      return {repeated: true, changed: false, status: (read.ctx.money?.status as string | undefined) ?? null};
    }
    const stored = storedFeeOf(read.ctx.money);
    if (!stored) {
      throw new HttpsError("failed-precondition", "This group has no fee.", {reason: "notPriced"});
    }
    if (!OWING.has(read.ctx.registrationStatus)) {
      throw new HttpsError("failed-precondition", "This group doesn't owe its fee yet.",
        {reason: "wrongStatus", status: read.ctx.registrationStatus});
    }
    const made = change(read.ctx, stored, read.people);
    if (!made) return {repeated: false, changed: false, status: (read.ctx.money?.status as string | undefined) ?? null};
    const state = writeMoney(tx, read.ctx, made.money, [{...made.entry, idempotencyKey: key}]);
    tx.set(read.ctx.regRef.collection("changes").doc(), {
      at: FieldValue.serverTimestamp(), by: made.entry.by, ...made.log,
    });
    return {repeated: false, changed: true, status: state?.status ?? null};
  });
}

const registrationIdOf = (data: Data): string => {
  const id = typeof data.registrationId === "string" ? data.registrationId : "";
  if (!id) throw invalid(["registrationId"]);
  return id;
};

const RECORD = "Only people who record payments can do this.";

/**
 * recordPayment — money.record records cash or a check received (Req 22):
 * `amount` in cents, `method` cash or check, `reference` (a check's number,
 * required; optional for cash).
 */
export const recordPayment = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "recordPayment", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const amount = data.amount;
    const method = data.method;
    const reference = readText(data.reference, 100);
    const problems = [
      ...(Number.isInteger(amount) && (amount as number) > 0 && (amount as number) <= MAX_AMOUNT ? [] : ["amount"]),
      ...(METHODS.includes(method as typeof METHODS[number]) ? [] : ["method"]),
      ...(reference === false || (method === "check" && !reference) ? ["reference"] : []),
    ];
    if (problems.length) throw invalid(problems);
    const registrationId = registrationIdOf(data);
    const key = readKey(data);
    const {eventRef} = await financeCall(uid, data, "money.record", RECORD);
    return changeMoney(eventRef, registrationId, key, (ctx) => {
      const figures = figuresOf(ctx.money, ctx.registrationStatus)!;
      const state = moneyState(figures);
      const split = allocatePayment(amount as number, {
        balanceDue: state.balanceDue, donationOwed: figures.donationPledged - figures.donationReceived,
      });
      const donation = (ctx.money?.donation ?? {}) as Data;
      return {
        money: {
          paid: figures.paid + split.feePart,
          ...(split.donationPart ? {donation: {...donation, received: figures.donationReceived + split.donationPart}} : {}),
        },
        entry: {
          kind: "payment", method: method as string, amount: amount as number, ...split,
          reference: reference || null, reason: null, by: uid!,
        },
        log: {action: "paymentRecorded", method},
      };
    });
  });
});

/**
 * adjustFee — money.record changes one group's fee by `amount` cents
 * (negative for a discount; never below $0 in total) with a `reason`
 * (Req 10).
 */
export const adjustFee = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "adjustFee", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const amount = data.amount;
    const reason = readText(data.reason, 200);
    const problems = [
      ...(Number.isInteger(amount) && amount !== 0 && Math.abs(amount as number) <= MAX_AMOUNT ? [] : ["amount"]),
      ...(reason ? [] : ["reason"]),
    ];
    if (problems.length) throw invalid(problems);
    const registrationId = registrationIdOf(data);
    const key = readKey(data);
    const {eventRef} = await financeCall(uid, data, "money.record", RECORD);
    return changeMoney(eventRef, registrationId, key, (ctx, stored) => {
      const kept = Array.isArray(ctx.money?.adjustments) ? ctx.money!.adjustments : [];
      const adjustments = [...kept, {amount, reason, by: uid, at: clock.now()}];
      const fee = withFinance(stored, adjustmentsOf({adjustments}), ctx.money?.noFee === true);
      return {
        money: {adjustments, fee},
        entry: {
          kind: "adjustment", method: null, amount: fee.total - stored.total, feePart: 0, donationPart: 0,
          reference: null, reason: reason as string, by: uid!,
        },
        log: {action: "feeAdjusted"},
      };
    });
  });
});

/**
 * setNoFee — money.record marks a group "No fee" (`on: true`), so it owes
 * nothing and gets no reminders, or owes its fee again (Req 10).
 */
export const setNoFee = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "setNoFee", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    if (typeof data.on !== "boolean") throw invalid(["on"]);
    const on = data.on;
    const reason = readText(data.reason, 200);
    if (reason === false) throw invalid(["reason"]);
    const registrationId = registrationIdOf(data);
    const key = readKey(data);
    const {eventRef} = await financeCall(uid, data, "money.record", RECORD);
    return changeMoney(eventRef, registrationId, key, (ctx, stored) => {
      if ((ctx.money?.noFee === true) === on) return null;
      const fee = withFinance(stored, adjustmentsOf(ctx.money), on);
      return {
        money: {noFee: on, fee},
        entry: {
          kind: "adjustment", method: null, amount: fee.total - stored.total, feePart: 0, donationPart: 0,
          reference: null, reason: reason || null, by: uid!, extra: {noFee: on},
        },
        log: {action: on ? "noFeeSet" : "noFeeCleared"},
      };
    });
  });
});

/**
 * applyNewPrices — money.refund prices chosen groups (`registrationIds`,
 * at most 50) by today's rules (Req 9): each person on their own pricing
 * date, today's group price, cap and add-ons, Finance's adjustments and No
 * fee kept. A group whose fee would not change records nothing. Returns
 * how many changed.
 */
export const applyNewPrices = onCall({timeoutSeconds: 120}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "applyNewPrices", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const ids = Array.isArray(data.registrationIds) ?
      [...new Set(data.registrationIds.filter((id): id is string => typeof id === "string" && id !== ""))] : [];
    if (ids.length === 0 || ids.length > 50) throw invalid(["registrationIds"]);
    const key = readKey(data);
    const {eventRef, event} = await financeCall(uid, data, "money.refund",
      "Only people who handle refunds can apply new prices.");
    const prices = moneyOf(event).prices;
    let changed = 0;
    const refused: Record<string, string> = {};
    for (const registrationId of ids) {
      try {
        const outcome = await changeMoney(eventRef, registrationId, `${key}:${registrationId}`, (ctx, stored, people) => {
          const fee = feeAtNewPrices({
            prices, people: feePeopleOf(people), stored, now: clock.now(),
            adjustments: adjustmentsOf(ctx.money), noFee: ctx.money?.noFee === true,
          });
          if (sameFee(stored, fee)) return null;
          return {
            money: {fee},
            entry: {
              kind: "adjustment", method: null, amount: fee.total - stored.total, feePart: 0, donationPart: 0,
              reference: null, reason: null, by: uid!, extra: {newPrices: true},
            },
            log: {action: "newPricesApplied"},
          };
        });
        if (outcome.changed) changed++;
      } catch (e) {
        if (!(e instanceof HttpsError)) throw e;
        refused[registrationId] = String((e.details as {reason?: string} | undefined)?.reason ?? e.code);
      }
    }
    return {changed, refused};
  });
});
