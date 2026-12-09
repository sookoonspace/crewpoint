/**
 * The money record (Spec #321 Req 2, 9, 10, 48, 49; Technical Decision 1;
 * #327). Every change to a registration's money goes through [writeMoney]
 * in the caller's transaction, which:
 *
 * - creates the ledger entries (`events/{id}/ledger/{entryId}`, append
 *   only: created here and nowhere else, never updated or deleted, each
 *   with an `idempotencyKey` that is also its ID, so a repeat records
 *   nothing new);
 * - keeps the figures and the derived state (balance due, Amount to pay,
 *   outstanding, Refund due, payment status) on the registration's money
 *   document;
 * - moves `moneyTally/current` by the difference between what the
 *   registration added before (`tallied`, kept on the money document) and
 *   what it adds now;
 * - copies only the payment status, never an amount, onto the
 *   registration, its group and the group's people (`paymentStatus`), for
 *   People's filter and the registration page.
 *
 * A registration's money counts while it owes its fee (submitted, pending,
 * or a group added by hand), or once money has moved. Waitlisted and draft
 * groups are never asked to pay.
 */
import {createHash} from "crypto";
import {FieldValue, Firestore, getFirestore} from "firebase-admin/firestore";
import {onDocumentUpdated} from "firebase-functions/v2/firestore";
import {moneyDoc, storedFeeOf} from "./fees";
import {MoneyFigures, MoneyState, moneyState, PaymentStatus, tallyShare, TallyShare} from "./state";

type Ref = FirebaseFirestore.DocumentReference;
type Data = FirebaseFirestore.DocumentData;
type Tx = FirebaseFirestore.Transaction;

export const LEDGER_KINDS = [
  "payment", "refund", "refundReversed", "adjustment", "transfer", "disputeOpened", "disputeWon", "disputeLost",
] as const;
export type LedgerKind = typeof LEDGER_KINDS[number];

/** A new ledger entry; [writeMoney] adds the registration, group and time. */
export interface LedgerEntry {
  kind: LedgerKind;
  /** cash, check, zelle or card; null for an adjustment. */
  method: string | null;
  /** Cents; an adjustment's is the change in the fee. */
  amount: number;
  feePart: number;
  donationPart: number;
  reference: string | null;
  reason: string | null;
  /** An account ID, never a name. */
  by: string;
  idempotencyKey: string;
  /** Anything else the kind needs (`noFee`, `newPrices`). */
  extra?: Record<string, unknown>;
}

/** Registration statuses whose fee is owed. */
const BILLED = new Set(["submitted", "pending", "added"]);

const num = (v: unknown): number => (typeof v === "number" && Number.isFinite(v) ? v : 0);

/** The ledger's reference for an idempotency key: its ID is the key's hash. */
export function ledgerRef(eventRef: Ref, idempotencyKey: string): Ref {
  return eventRef.collection("ledger").doc(createHash("sha256").update(idempotencyKey).digest("hex").slice(0, 40));
}

/** The tally's reference. */
export const moneyTallyRef = (eventRef: Ref): Ref => eventRef.collection("moneyTally").doc("current");

/**
 * A registration's figures, or null when its money does not count: no fee
 * and nothing moved, or not owing (waitlisted, draft) with nothing moved.
 */
export function figuresOf(money: Data | undefined, registrationStatus: string): MoneyFigures | null {
  const fee = storedFeeOf(money);
  const paid = num(money?.paid);
  const refunded = num(money?.refunded);
  const pending = num(money?.pending);
  const donationReceived = num(money?.donation?.received);
  const moved = paid !== 0 || refunded !== 0 || pending !== 0 || donationReceived !== 0;
  if (!moved && (!fee || !BILLED.has(registrationStatus))) return null;
  return {
    fee: fee?.total ?? 0,
    noFee: money?.noFee === true,
    paid, refunded, pending,
    donationPledged: num(money?.donation?.pledged),
    donationReceived,
    disputeOpen: money?.disputeOpen === true,
    cancelled: registrationStatus === "cancelled",
  };
}

/** What changes the tally by going from [was] to [now]. */
export function tallyDelta(was: TallyShare | null, now: TallyShare | null): Record<string, number> {
  const delta: Record<string, number> = {};
  const keys = ["billed", "paid", "pending", "outstanding", "refunded", "refundDue",
    "donationsPledged", "donationsReceived"] as const;
  for (const k of keys) {
    const d = num(now?.[k]) - num(was?.[k]);
    if (d !== 0) delta[k] = d;
  }
  const statuses = new Set([...Object.keys(was?.statuses ?? {}), ...Object.keys(now?.statuses ?? {})]);
  for (const s of statuses) {
    const d = num(now?.statuses?.[s as PaymentStatus]) - num(was?.statuses?.[s as PaymentStatus]);
    if (d !== 0) delta[`statuses.${s}`] = d;
  }
  return delta;
}

/** A document holding a copied payment status, and the status it holds. */
export interface Mirror {
  ref: Ref;
  paymentStatus: unknown;
}

export const mirrorOf = (doc: FirebaseFirestore.DocumentSnapshot): Mirror =>
  ({ref: doc.ref, paymentStatus: doc.data()?.paymentStatus ?? null});

export interface MoneyContext {
  eventRef: Ref;
  regRef: Ref;
  /** The registration's status after this transaction's writes. */
  registrationStatus: string;
  /** The registration's `paymentStatus` now (null when new). */
  registrationPaymentStatus: unknown;
  /** The money document as read in this transaction (undefined when none). */
  money: Data | undefined;
  group: Mirror | null;
  /** The group's people as they will be after this transaction. */
  people: Mirror[];
}

/**
 * Writes [change] to the registration's money document with its derived
 * state, the ledger [entries], the tally and the copied status; see the
 * module comment. The caller has read [ctx] in the same transaction and
 * checked the entries' idempotency keys.
 */
export function writeMoney(tx: Tx, ctx: MoneyContext, change: Data = {}, entries: LedgerEntry[] = []): MoneyState | null {
  const after = {...ctx.money, ...change};
  const figures = figuresOf(after, ctx.registrationStatus);
  const state = figures ? moneyState(figures) : null;
  const share = figures && state ? tallyShare(figures, state) : null;
  const was = (ctx.money?.tallied ?? null) as TallyShare | null;
  const now = FieldValue.serverTimestamp();

  for (const e of entries) {
    const {extra, ...entry} = e;
    tx.create(ledgerRef(ctx.eventRef, e.idempotencyKey), {
      ...entry, ...(extra ?? {}), registrationId: ctx.regRef.id, at: now,
    });
  }

  const derived = {
    balanceDue: state?.balanceDue ?? null,
    amountToPay: state?.amountToPay ?? null,
    outstanding: state?.outstanding ?? null,
    refundDue: state?.refundDue ?? null,
    status: state?.status ?? null,
    tallied: share,
  };
  if (ctx.money === undefined) {
    tx.set(moneyDoc(ctx.regRef), {...change, ...derived, updatedAt: now});
  } else {
    tx.update(moneyDoc(ctx.regRef), {...change, ...derived, updatedAt: now});
  }

  const delta = tallyDelta(was, share);
  if (Object.keys(delta).length > 0) {
    const increments: Record<string, unknown> = {updatedAt: now};
    const statuses: Record<string, unknown> = {};
    for (const [k, d] of Object.entries(delta)) {
      if (k.startsWith("statuses.")) statuses[k.slice("statuses.".length)] = FieldValue.increment(d);
      else increments[k] = FieldValue.increment(d);
    }
    if (Object.keys(statuses).length > 0) increments.statuses = statuses;
    tx.set(moneyTallyRef(ctx.eventRef), increments, {merge: true});
  }

  const status = state?.status ?? null;
  const copy = (m: Mirror) => {
    if (m.paymentStatus === status) return;
    tx.update(m.ref, {paymentStatus: status ?? FieldValue.delete()});
  };
  copy({ref: ctx.regRef, paymentStatus: ctx.registrationPaymentStatus});
  if (ctx.group) copy(ctx.group);
  ctx.people.forEach(copy);
  return state;
}

/**
 * Reads a registration's money context in [tx]: the registration, its
 * money document, its group and the group's people. Null when the
 * registration does not exist.
 */
export async function readMoneyContext(tx: Tx, eventRef: Ref, registrationId: string): Promise<{
  ctx: MoneyContext;
  registration: Data;
  people: FirebaseFirestore.QueryDocumentSnapshot[];
} | null> {
  const regRef = eventRef.collection("registrations").doc(registrationId);
  const reg = await tx.get(regRef);
  if (!reg.exists) return null;
  const r = reg.data()!;
  const groupRef = typeof r.groupId === "string" && r.groupId ? eventRef.collection("groups").doc(r.groupId) : null;
  const [money, group, people] = await Promise.all([
    tx.get(moneyDoc(regRef)),
    groupRef ? tx.get(groupRef) : Promise.resolve(null),
    groupRef ? tx.get(eventRef.collection("participants").where("groupId", "==", groupRef.id)) : Promise.resolve(null),
  ]);
  return {
    registration: r,
    people: people?.docs ?? [],
    ctx: {
      eventRef, regRef,
      registrationStatus: String(r.status ?? ""),
      registrationPaymentStatus: r.paymentStatus ?? null,
      money: money.exists ? money.data() : undefined,
      group: group?.exists ? mirrorOf(group) : null,
      people: (people?.docs ?? []).map(mirrorOf),
    },
  };
}

/** Works a registration's money state out again, as its status changed. */
export async function syncMoneyNow(firestore: Firestore, eventId: string, registrationId: string): Promise<void> {
  const eventRef = firestore.collection("events").doc(eventId);
  await firestore.runTransaction(async (tx) => {
    const read = await readMoneyContext(tx, eventRef, registrationId);
    if (!read || read.ctx.money === undefined) return;
    writeMoney(tx, read.ctx);
  });
}

/**
 * onMoneyRegistrationStatus — a registration's status changed (approved,
 * waitlisted, an offer accepted, cancelled, reinstated): whether its money
 * counts may have changed, so its state, the tally and the copied status
 * follow.
 */
export const onMoneyRegistrationStatus = onDocumentUpdated(
  "events/{eventId}/registrations/{registrationId}",
  async (event) => {
    if (event.data?.before.data()?.status === event.data?.after.data()?.status) return;
    await syncMoneyNow(getFirestore(), event.params.eventId, event.params.registrationId);
  }
);
