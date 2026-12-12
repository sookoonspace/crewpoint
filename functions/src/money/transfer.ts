/**
 * Merging duplicates moves the money (Spec #321 Req 36; L26; #333): every
 * payment, refund, pending report and donation of the merged registration
 * goes to the kept one, recorded as a `transfer` ledger entry on each side
 * (out with negative amounts, in with positive ones), in the merge's own
 * transaction. The kept registration's fee is worked out again when its new
 * people arrive (`onFeePeopleWritten`), so an overpayment shows as Refund
 * due. Nothing is charged or refunded.
 */
import {FieldValue} from "firebase-admin/firestore";
import {MoneyContext, readMoneyContext, writeMoney} from "./record";

type Ref = FirebaseFirestore.DocumentReference;
type Tx = FirebaseFirestore.Transaction;
type Data = FirebaseFirestore.DocumentData;

const num = (v: unknown): number => (typeof v === "number" && Number.isFinite(v) ? v : 0);

export interface MergeMoney {
  keep: MoneyContext | null;
  merge: MoneyContext | null;
  reports: FirebaseFirestore.QueryDocumentSnapshot[];
}

/** Reads both registrations' money and the merged one's pending reports; call before any write. */
export async function readMergeMoney(tx: Tx, eventRef: Ref, keepId: string, mergeId: string): Promise<MergeMoney> {
  const [keep, merge, reports] = await Promise.all([
    readMoneyContext(tx, eventRef, keepId),
    readMoneyContext(tx, eventRef, mergeId),
    tx.get(eventRef.collection("paymentReports").where("registrationId", "==", mergeId)),
  ]);
  return {keep: keep?.ctx ?? null, merge: merge?.ctx ?? null, reports: reports.docs};
}

/** Whether the merged registration has money to move. */
export function hasMoneyToMove(m: MergeMoney): boolean {
  const money = m.merge?.money;
  return !!money && (num(money.paid) !== 0 || num(money.refunded) !== 0 || num(money.pending) !== 0 ||
    num(money.donation?.received) !== 0 || num(money.donation?.pledged) !== 0);
}

/**
 * Moves the merged registration's money into the kept one (see the module
 * comment); [mergedStatus] is the merged registration's status after the
 * merge. Returns whether anything moved.
 */
export function moveMoney(tx: Tx, m: MergeMoney, {by, keepGroupId, mergedStatus}: {
  by: string; keepGroupId: string; mergedStatus: string;
}): boolean {
  if (!m.merge || !m.keep) return false;
  m.merge.registrationStatus = mergedStatus;
  // Its people move or are removed by the merge; the kept group's status
  // reaches them when its fee is worked out again.
  m.merge.people = [];
  if (!hasMoneyToMove(m)) {
    if (m.merge.money) writeMoney(tx, m.merge);
    return false;
  }
  const from = m.merge.money!;
  const into = m.keep.money ?? {};
  const fd = (from.donation ?? {}) as Data;
  const kd = (into.donation ?? {}) as Data;
  const paid = num(from.paid);
  const refunded = num(from.refunded);
  const pending = num(from.pending);
  const donation = {
    pledged: num(fd.pledged), processingHelp: num(fd.processingHelp), received: num(fd.received),
  };
  const feeNet = paid - refunded;
  const mergeId = m.merge.regRef.id;
  const keepId = m.keep.regRef.id;
  const moved = {paid, refunded, pending, donationPledged: donation.pledged, donationReceived: donation.received};

  writeMoney(tx, m.merge, {
    paid: 0, refunded: 0, pending: 0, donation: {pledged: 0, processingHelp: 0, received: 0},
    checkout: FieldValue.delete(),
  }, [{
    kind: "transfer", method: null, amount: -(feeNet + donation.received), feePart: -feeNet,
    donationPart: -donation.received, reference: null, reason: null, by,
    idempotencyKey: `merge:${mergeId}:out`, extra: {to: keepId, moved},
  }]);
  writeMoney(tx, m.keep, {
    paid: num(into.paid) + paid, refunded: num(into.refunded) + refunded, pending: num(into.pending) + pending,
    donation: {
      ...kd,
      pledged: num(kd.pledged) + donation.pledged,
      processingHelp: num(kd.processingHelp) + donation.processingHelp,
      received: num(kd.received) + donation.received,
    },
  }, [{
    kind: "transfer", method: null, amount: feeNet + donation.received, feePart: feeNet,
    donationPart: donation.received, reference: null, reason: null, by,
    idempotencyKey: `merge:${mergeId}:in`, extra: {from: mergeId, moved},
  }]);
  // Pending Zelle and check reports are confirmed on the kept registration.
  for (const r of m.reports) {
    if (r.data().status === "pending") tx.update(r.ref, {registrationId: keepId, groupId: keepGroupId});
  }
  return true;
}
