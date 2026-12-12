/**
 * Fees for every group in a priced event, however it arrived (Spec #321
 * Req 11, L37; #326). Registering, editing and completing price a group in
 * their own transactions; this covers the rest:
 *
 * - A group added by hand or imported gets a quiet registration, status and
 *   kind `added` (owner decision on #326), holding its fee and later its
 *   payments. It is not linked from the group, takes no places, is never
 *   anyone's "my registration", and stays "Added by organizer" on screens
 *   and exports; a "complete your registration" link upgrades it in place.
 * - Any change to a group's people (added at the door, moved, removed,
 *   merged) works its fee out again, keeping the lines already priced.
 * - When an event first gets prices, every group is priced at that day.
 *
 * Groups answering a personal RSVP link carry no fee (Req 14).
 */
import {onDocumentUpdated, onDocumentWritten} from "firebase-functions/v2/firestore";
import {FieldValue, Firestore, getFirestore} from "firebase-admin/firestore";
import {clock} from "../utils/clock";
import {FeePerson, feeToStore, moneyDoc, sameFee, storedFeeOf} from "./fees";
import {moneyOf} from "./moneyOf";
import {mirrorOf, writeMoney} from "./record";
import {hasPrices} from "./settings";

/** The kind and status of a quiet registration for a group added by hand. */
export const ADDED = "added";

/** The ID of a group's quiet registration. */
export const addedRegistrationId = (groupId: string) => `added_${groupId}`;

/** A group's active people as priced, in a stable order. */
export function feePeopleOf(docs: FirebaseFirestore.QueryDocumentSnapshot[]): FeePerson[] {
  return docs
    .filter((d) => d.data().status !== "cancelled")
    .sort((a, b) => a.id.localeCompare(b.id))
    .map((d) => ({
      id: d.id,
      categoryId: typeof d.data().categoryId === "string" ? d.data().categoryId : null,
      addOns: Array.isArray(d.data().signUps) ? d.data().signUps.map(String) : [],
    }));
}

export type PriceOutcome = "priced" | "unchanged" | "skipped";

/**
 * Works one group's fee out again in a transaction, creating its quiet
 * registration when it has none. Skips an event without prices, a group
 * on a personal RSVP link or with an RSVP registration, and a cancelled
 * registration.
 */
export async function priceGroupNow(
  firestore: Firestore,
  eventId: string,
  groupId: string,
  now = clock.now()
): Promise<PriceOutcome> {
  const eventRef = firestore.collection("events").doc(eventId);
  return firestore.runTransaction(async (tx): Promise<PriceOutcome> => {
    const eventDoc = await tx.get(eventRef);
    const event = eventDoc.data();
    if (!event) return "skipped";
    const money = moneyOf(event);
    if (!hasPrices(money)) return "skipped";
    const groupRef = eventRef.collection("groups").doc(groupId);
    const [group, registrations, people, links] = await Promise.all([
      tx.get(groupRef),
      tx.get(eventRef.collection("registrations").where("groupId", "==", groupId).limit(5)),
      tx.get(eventRef.collection("participants").where("groupId", "==", groupId)),
      tx.get(eventRef.collection("registrationLinks").where("groupId", "==", groupId).where("active", "==", true).limit(1)),
    ]);
    if (!group.exists) return "skipped";
    const linked = group.data()!.registrationId;
    const registration = typeof linked === "string" ?
      registrations.docs.find((d) => d.id === linked) ?? null :
      registrations.docs.find((d) => d.data().status !== "cancelled") ?? null;
    if (registration && (registration.data().kind === "rsvp" || registration.data().status === "cancelled")) {
      return "skipped";
    }
    if (!registration && !links.empty) return "skipped";
    const active = people.docs.filter((d) => d.data().status !== "cancelled");
    if (!registration && active.length === 0) return "skipped";

    const regRef = registration?.ref ?? eventRef.collection("registrations").doc(addedRegistrationId(groupId));
    const moneySnap = await tx.get(moneyDoc(regRef));
    const fee = feeToStore({
      prices: money.prices, priced: true, money: moneySnap.data(), now,
      people: feePeopleOf(active),
    })!;
    // Lines already stored keep their order, so a repeat changes nothing.
    const storedOrder = new Map((storedFeeOf(moneySnap.data())?.lines ?? []).map((l, i) => [l.personId, i]));
    fee.lines.sort((a, b) => (storedOrder.get(a.personId) ?? Infinity) - (storedOrder.get(b.personId) ?? Infinity));
    if (sameFee(storedFeeOf(moneySnap.data()), fee)) return "unchanged";

    const stamp = FieldValue.serverTimestamp();
    if (!registration) {
      tx.set(regRef, {
        groupId, kind: ADDED, status: ADDED, contactUid: null, size: active.length,
        createdAt: stamp, updatedAt: stamp,
      });
    } else if (registration.data().status === ADDED) {
      tx.update(regRef, {size: active.length, updatedAt: stamp});
    }
    writeMoney(tx, {
      eventRef, regRef, registrationStatus: registration?.data().status ?? ADDED,
      registrationPaymentStatus: registration?.data().paymentStatus ?? null,
      registrationRefundOwed: registration?.data().refundOwed === true,
      money: moneySnap.exists ? moneySnap.data() : undefined, group: mirrorOf(group),
      people: people.docs.map(mirrorOf),
    }, {fee});
    return "priced";
  });
}

/**
 * onFeePeopleWritten — a person added, changed, moved or removed: their
 * group's fee follows (Req 9, 11), in a priced event. Only fields that
 * change a fee matter.
 */
export const onFeePeopleWritten = onDocumentWritten(
  "events/{eventId}/participants/{participantId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    const fields = ["groupId", "categoryId", "status", "signUps"];
    if (before && after && fields.every((f) => JSON.stringify(before[f]) === JSON.stringify(after[f]))) return;
    const groups = new Set([before?.groupId, after?.groupId].filter((g): g is string => typeof g === "string"));
    for (const groupId of groups) await priceGroupNow(getFirestore(), event.params.eventId, groupId);
  }
);

/** Whether an event update gave it prices for the first time. */
export function pricesSet(
  before: FirebaseFirestore.DocumentData | undefined,
  after: FirebaseFirestore.DocumentData | undefined
): boolean {
  return after !== undefined && hasPrices(moneyOf(after)) && !(before !== undefined && hasPrices(moneyOf(before)));
}

/** Prices every group of an event, a few at a time. */
export async function priceAllGroups(firestore: Firestore, eventId: string): Promise<number> {
  const groups = await firestore.collection("events").doc(eventId).collection("groups").select().get();
  let priced = 0;
  const ids = groups.docs.map((d) => d.id);
  for (let i = 0; i < ids.length; i += 5) {
    const outcomes = await Promise.all(ids.slice(i, i + 5).map((id) => priceGroupNow(firestore, eventId, id)));
    priced += outcomes.filter((o) => o === "priced").length;
  }
  return priced;
}

/**
 * onPricesSet — an event got prices for the first time: every group
 * already in it is priced at that day's rules (Req 11), registered or not.
 */
export const onPricesSet = onDocumentUpdated({document: "events/{eventId}", timeoutSeconds: 540}, async (event) => {
  if (!pricesSet(event.data?.before.data(), event.data?.after.data())) return;
  await priceAllGroups(getFirestore(), event.params.eventId);
});
