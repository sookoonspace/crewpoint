import {onCall, HttpsError} from "firebase-functions/v2/https";
import {logger} from "firebase-functions/v2";
import {FieldValue, Firestore, getFirestore} from "firebase-admin/firestore";
import {withStructuredLogs} from "../utils/logging";
import {requirePermission} from "../events/members";
import {recalculateEvent} from "../counts/recalculate";
import {clock} from "../utils/clock";
import {duplicateKeys} from "./duplicates";
import {moveMoney, readMergeMoney} from "../money/transfer";
import {applyRegistrationMembership} from "./membership";
import {offerOnwardNow} from "./offers";

/**
 * Likely duplicates and merging (Spec #233 Req 38-42; #250, B-11).
 *
 * After a registration goes in, `flagDuplicates` works out each person's
 * match keys (`duplicates.ts`) and looks them up in
 * `events/{id}/duplicateKeys/{key}` (`entries` of `{registrationId,
 * participantId}`, server only), then adds its own. A match with another
 * live registration opens `duplicatePairs/{a__b}` (`registrationIds`,
 * `matches` of `{a, b}` participant IDs, `status` open, cleared or
 * merged; server only), adds each to the other's `duplicateOf`, and marks
 * both groups' people `possibleDuplicate` for People's filter. The
 * registration always goes in and the submitter is never told (Req 38). A
 * cleared pair is never opened again (Req 41).
 *
 * `mergeRegistrations` (`registrations.manage`) keeps one registration:
 * people not already present move into its group, people marked the same
 * stay once with their blank answers filled from the other, the other
 * registration is `cancelled` with `cancelReason: merged` and
 * `mergedInto`, places and counts follow at once, both change logs record
 * it, and what registering gave the other contact and adults is taken
 * back unless they are adults of the kept group (Req 40). Money moves to the
 * kept registration with a `transfer` entry on each side and is logged as
 * `moneyMoved` (`money/transfer.ts`, Spec #321 Req 36, #333).
 */

const db = () => getFirestore();
type Data = FirebaseFirestore.DocumentData;
type Ref = FirebaseFirestore.DocumentReference;

const pairId = (a: string, b: string) => [a, b].sort().join("__");
const live = (status: unknown) => ["submitted", "pending", "waitlisted"].includes(String(status));

/** Flags likely duplicates of [registrationId] (Req 38). Never throws. */
export async function flagDuplicates(firestore: Firestore, eventId: string, registrationId: string): Promise<void> {
  try {
    const eventRef = firestore.collection("events").doc(eventId);
    const reg = (await eventRef.collection("registrations").doc(registrationId).get()).data();
    if (!reg || !live(reg.status)) return;
    const people = await eventRef.collection("participants").where("registrationId", "==", registrationId).get();
    if (people.empty) return;
    const privates = await firestore.getAll(...people.docs.map((p) => p.ref.collection("private").doc("details")));
    const contactIndex = people.docs.findIndex((p) => p.data().uid === reg.contactUid);
    const contactDetails = contactIndex >= 0 ? privates[contactIndex].data() ?? {} : {};
    const contact = {email: contactDetails.email ?? null, phone: contactDetails.phone ?? null};
    const mine = people.docs.flatMap((p, i) => duplicateKeys(
      {name: String(p.data().name ?? ""), birthDate: privates[i].data()?.birthDate ?? null}, contact,
    ).map((k) => ({...k, participantId: p.id})));
    if (mine.length === 0) return;

    const keyRefs = [...new Set(mine.map((k) => k.key))].map((k) => eventRef.collection("duplicateKeys").doc(k));
    const keyDocs = await firestore.getAll(...keyRefs);
    const found = new Map<string, Array<{a: string; b: string}>>();
    for (const k of mine) {
      const entries = (keyDocs.find((d) => d.id === k.key)?.data()?.entries ?? []) as
        Array<{registrationId: string; participantId: string}>;
      for (const e of entries) {
        if (e.registrationId === registrationId) continue;
        const list = found.get(e.registrationId) ?? [];
        if (!list.some((m) => m.a === k.participantId && m.b === e.participantId)) {
          list.push({a: k.participantId, b: e.participantId});
        }
        found.set(e.registrationId, list);
      }
    }
    const batch = firestore.batch();
    for (const k of mine) {
      batch.set(eventRef.collection("duplicateKeys").doc(k.key), {
        entries: FieldValue.arrayUnion({registrationId, participantId: k.participantId}),
      }, {merge: true});
    }
    const others = found.size ?
      await firestore.getAll(...[...found.keys()].map((id) => eventRef.collection("registrations").doc(id))) : [];
    const pairDocs = found.size ?
      await firestore.getAll(...[...found.keys()].map((id) => eventRef.collection("duplicatePairs").doc(pairId(registrationId, id)))) : [];
    const flagged: string[] = [];
    others.forEach((other, i) => {
      if (!other.exists || !live(other.data()!.status)) return;
      const pair = pairDocs[i];
      if (pair.exists && pair.data()!.status !== "open") return;
      // Stored with the pair's first registration as `a`.
      const [first] = [registrationId, other.id].sort();
      const matches = found.get(other.id)!.map((m) => first === registrationId ? m : {a: m.b, b: m.a});
      batch.set(pair.ref, {
        registrationIds: [registrationId, other.id].sort(), matches, status: "open",
        ...(pair.exists ? {} : {createdAt: FieldValue.serverTimestamp()}), updatedAt: FieldValue.serverTimestamp(),
      }, {merge: true});
      batch.update(other.ref, {duplicateOf: FieldValue.arrayUnion(registrationId)});
      flagged.push(other.id);
    });
    if (flagged.length > 0) {
      batch.update(eventRef.collection("registrations").doc(registrationId), {duplicateOf: FieldValue.arrayUnion(...flagged)});
    }
    await batch.commit();
    for (const id of flagged.length ? [registrationId, ...flagged] : []) await markPeople(eventRef, id, true);
  } catch (e) {
    logger.error(`Flagging duplicates of ${registrationId} failed`, e);
  }
}

/** Sets `possibleDuplicate` on a registration's people. */
async function markPeople(eventRef: Ref, registrationId: string, on: boolean): Promise<void> {
  const people = await eventRef.collection("participants").where("registrationId", "==", registrationId).get();
  if (people.empty) return;
  const batch = db().batch();
  people.docs.forEach((p) => batch.update(p.ref, {possibleDuplicate: on}));
  await batch.commit();
}

/** After a pair closes, whether [registrationId] still has an open one. */
async function refreshMark(eventRef: Ref, registrationId: string): Promise<void> {
  const reg = (await eventRef.collection("registrations").doc(registrationId).get()).data();
  const open = Array.isArray(reg?.duplicateOf) && reg!.duplicateOf.length > 0 && live(reg!.status);
  await markPeople(eventRef, registrationId, open);
}

async function managed(uid: string | undefined, eventId: unknown) {
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  if (typeof eventId !== "string" || !eventId) throw new HttpsError("invalid-argument", "eventId is required.");
  const eventRef = db().collection("events").doc(eventId);
  const eventDoc = await eventRef.get();
  if (!eventDoc.exists) throw new HttpsError("not-found", "We couldn't find this event.");
  await requirePermission(null, eventRef, eventDoc.data()!, uid, "registrations.manage",
    "You don't have permission to manage registrations.");
  return {eventRef, event: eventDoc.data()!};
}

/** A registration's side of a pair, for the side-by-side view. */
async function side(eventRef: Ref, registrationId: string) {
  const reg = (await eventRef.collection("registrations").doc(registrationId).get()).data() ?? {};
  const [group, people] = await Promise.all([
    eventRef.collection("groups").doc(String(reg.groupId)).get(),
    eventRef.collection("participants").where("registrationId", "==", registrationId).get(),
  ]);
  const contact = people.docs.find((p) => p.data().uid === reg.contactUid);
  return {
    registrationId,
    status: reg.status ?? null,
    groupName: String(group.data()?.name ?? ""),
    contactName: contact ? String(contact.data().name ?? "") : "",
    submittedAt: reg.submittedAt?.toMillis?.() ?? null,
    people: people.docs.map((p) => ({id: p.id, name: String(p.data().name ?? ""), categoryId: p.data().categoryId ?? null})),
  };
}

/**
 * getDuplicates — the open pairs (Req 39), each with both registrations
 * side by side (group, status, contact and people by name and age band)
 * and the people the matcher paired. Never birth dates or contact details.
 */
export const getDuplicates = onCall({timeoutSeconds: 60}, async (request) => {
  const uid = request.auth?.uid;
  return withStructuredLogs({op: "getDuplicates", uid: uid ?? null, args: {eventId: request.data?.eventId}}, async () => {
    const {eventRef} = await managed(uid, request.data?.eventId);
    const pairs = await eventRef.collection("duplicatePairs").where("status", "==", "open").limit(100).get();
    return {
      pairs: await Promise.all(pairs.docs.map(async (p) => {
        const [a, b] = p.data().registrationIds as string[];
        return {pairId: p.id, a: await side(eventRef, a), b: await side(eventRef, b), matches: p.data().matches ?? []};
      })),
    };
  });
});

/** clearDuplicate — "Not a duplicate": the pair is closed for good (Req 41). */
export const clearDuplicate = onCall({timeoutSeconds: 60}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Record<string, unknown>;
  return withStructuredLogs({op: "clearDuplicate", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const {eventRef} = await managed(uid, data.eventId);
    const ref = eventRef.collection("duplicatePairs").doc(String(data.pairId ?? ""));
    const pair = await ref.get();
    if (!pair.exists) throw new HttpsError("not-found", "We couldn't find this pair.");
    const [a, b] = pair.data()!.registrationIds as string[];
    const batch = db().batch();
    batch.update(ref, {status: "cleared", clearedBy: uid, updatedAt: FieldValue.serverTimestamp()});
    batch.update(eventRef.collection("registrations").doc(a), {duplicateOf: FieldValue.arrayRemove(b)});
    batch.update(eventRef.collection("registrations").doc(b), {duplicateOf: FieldValue.arrayRemove(a)});
    for (const [x, y] of [[a, b], [b, a]]) {
      batch.set(eventRef.collection("registrations").doc(x).collection("changes").doc(), {
        at: FieldValue.serverTimestamp(), by: uid, action: "notDuplicate", of: y,
      });
    }
    await batch.commit();
    await refreshMark(eventRef, a);
    await refreshMark(eventRef, b);
    return {cleared: true};
  });
});

/** [keep] with blank values filled from [other], at the top level. */
function filled(keep: Data, other: Data): Data {
  const out: Data = {};
  for (const [k, v] of Object.entries(other)) {
    if (keep[k] === undefined || keep[k] === null || keep[k] === "") out[k] = v;
  }
  return out;
}

/**
 * mergeRegistrations — merges `mergeId` into `keepId` (Req 39-42),
 * `same` listing `{keep, merge}` participant IDs that are one person.
 * Refused for a cancelled registration or one merged with itself
 * (`wrongStatus`), and for `same` people not in their registrations
 * (`invalid`).
 */
export const mergeRegistrations = onCall({timeoutSeconds: 120}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Record<string, unknown>;
  const keepId = typeof data.keepId === "string" ? data.keepId : "";
  const mergeId = typeof data.mergeId === "string" ? data.mergeId : "";
  const same = Array.isArray(data.same) ?
    (data.same as Array<Record<string, unknown>>).filter((s) => typeof s?.keep === "string" && typeof s?.merge === "string")
      .map((s) => ({keep: String(s.keep), merge: String(s.merge)})) : [];
  return withStructuredLogs({op: "mergeRegistrations", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const {eventRef} = await managed(uid, data.eventId);
    if (!keepId || !mergeId || keepId === mergeId) {
      throw new HttpsError("failed-precondition", "Choose two registrations to merge.", {reason: "wrongStatus"});
    }
    const outcome = await db().runTransaction(async (tx) => {
      const regs = eventRef.collection("registrations");
      const tallyRef = eventRef.collection("registrationTally").doc("current");
      const [eventDoc, keepDoc, mergeDoc, tally, keepPeople, mergePeople] = await Promise.all([
        tx.get(eventRef), tx.get(regs.doc(keepId)), tx.get(regs.doc(mergeId)), tx.get(tallyRef),
        tx.get(eventRef.collection("participants").where("registrationId", "==", keepId)),
        tx.get(eventRef.collection("participants").where("registrationId", "==", mergeId)),
      ]);
      const keep = keepDoc.data();
      const merge = mergeDoc.data();
      if (!keep || !merge || !live(keep.status) || !live(merge.status)) {
        throw new HttpsError("failed-precondition", "Only registrations still in can be merged.", {reason: "wrongStatus"});
      }
      const keepIds = new Set(keepPeople.docs.map((d) => d.id));
      const mergeIds = new Set(mergePeople.docs.map((d) => d.id));
      if (same.some((s) => !keepIds.has(s.keep) || !mergeIds.has(s.merge)) ||
        new Set(same.map((s) => s.merge)).size !== same.length) {
        throw new HttpsError("invalid-argument", "Some people aren't in those registrations.", {reason: "invalid"});
      }
      const keepGroupRef = eventRef.collection("groups").doc(String(keep.groupId));
      const mergeGroupRef = eventRef.collection("groups").doc(String(merge.groupId));
      const sameMerge = new Map(same.map((s) => [s.merge, s.keep]));
      const pairedRefs = same.flatMap((s) => [
        eventRef.collection("participants").doc(s.keep).collection("private").doc("details"),
        eventRef.collection("participants").doc(s.merge).collection("private").doc("details"),
      ]);
      const [keepGroup, mergeGroup, pairRef, ...privates] = await Promise.all([
        tx.get(keepGroupRef), tx.get(mergeGroupRef),
        tx.get(eventRef.collection("duplicatePairs").doc(pairId(keepId, mergeId))),
        ...pairedRefs.map((r) => tx.get(r)),
      ]);
      const membership = await applyRegistrationMembership.read(tx, eventRef, mergeDoc.ref, {
        event: eventDoc.data()!, groupId: mergeGroupRef.id, adults: mergeGroup.data()?.adultUids ?? [],
        contactUid: merge.contactUid,
      });
      const mergeMoney = await readMergeMoney(tx, eventRef, keepId, mergeId);
      const now = FieldValue.serverTimestamp();
      const keepPerson = new Map(keepPeople.docs.map((d) => [d.id, d]));

      // People: the same ones once, with blanks filled; the rest move.
      let moved = 0;
      for (const p of mergePeople.docs) {
        const into = sameMerge.get(p.id);
        if (into) {
          const k = keepPerson.get(into)!.data();
          const m = p.data();
          const fill: Data = {
            fields: {...(m.fields ?? {}), ...(k.fields ?? {})},
            ...(k.categoryId ? {} : {categoryId: m.categoryId ?? null}),
            ...(k.uid || !m.uid ? {} : {uid: m.uid}),
            ...(k.arrivalAt || !m.arrivalAt ? {} : {arrivalAt: m.arrivalAt}),
            ...(k.departureAt || !m.departureAt ? {} : {departureAt: m.departureAt}),
            waiverVersions: {...(m.waiverVersions ?? {}), ...(k.waiverVersions ?? {})},
            updatedAt: now,
          };
          tx.update(keepPerson.get(into)!.ref, fill);
          const i = same.findIndex((s) => s.merge === p.id);
          const kPriv = privates[i * 2].data() ?? {};
          const mPriv = privates[i * 2 + 1].data() ?? {};
          tx.set(privates[i * 2].ref, {
            ...filled(kPriv, mPriv), fields: {...(mPriv.fields ?? {}), ...(kPriv.fields ?? {})}, updatedAt: now,
          }, {merge: true});
          tx.delete(privates[i * 2 + 1].ref);
          tx.delete(p.ref.collection("private").doc("waivers"));
          tx.delete(p.ref);
        } else {
          tx.update(p.ref, {
            groupId: keepGroupRef.id, registrationId: keepId, registrationStatus: keep.status,
            possibleDuplicate: false, updatedAt: now,
          });
          moved++;
        }
      }
      // Places: the merged registration's people leave its count; those
      // who moved join the kept one's.
      const counted = (s: string) => s === "submitted" || s === "pending";
      const used = typeof tally.data()?.placesUsed === "number" ? tally.data()!.placesUsed : 0;
      const delta = (counted(keep.status) ? moved : 0) - (counted(merge.status) ? mergePeople.size : 0);
      tx.set(tallyRef, {placesUsed: Math.max(0, used + delta), updatedAt: now}, {merge: true});

      const remaining = (keep.duplicateOf ?? []).filter((id: string) => id !== mergeId);
      tx.update(keepDoc.ref, {size: keepPeople.size + moved, duplicateOf: remaining, updatedAt: now});
      tx.update(mergeDoc.ref, {
        status: "cancelled", cancelReason: "merged", mergedInto: keepId, duplicateOf: [], offer: null,
        waitlistPosition: null, updatedAt: now,
      });
      if (mergeGroup.exists) tx.update(mergeGroupRef, {registrationStatus: "cancelled", updatedAt: now});
      if (keepGroup.exists) tx.update(keepGroupRef, {updatedAt: now});
      if (pairRef.exists) tx.update(pairRef.ref, {status: "merged", updatedAt: now});
      // Payments, refunds, reports and donations move to the kept
      // registration (Spec #321 Req 36, #333); nothing is charged or refunded.
      const moneyMoved = moveMoney(tx, mergeMoney, {by: uid!, keepGroupId: keepGroupRef.id, mergedStatus: "cancelled"});
      tx.set(keepDoc.ref.collection("changes").doc(), {
        at: now, by: uid, action: "merged", from: mergeId, moved, same: same.length, ...(moneyMoved ? {moneyMoved: true} : {}),
      });
      tx.set(mergeDoc.ref.collection("changes").doc(), {
        at: now, by: uid, action: "mergedInto", into: keepId, ...(moneyMoved ? {moneyMoved: true} : {}),
      });
      // The other contact and adults lose what registering gave them,
      // unless the kept group still gives it (Req 40, B-11).
      applyRegistrationMembership.write(tx, membership, "cancelled");
      return {moved, kept: same.length, remaining: remaining.length};
    });
    await refreshMark(eventRef, keepId);
    await recalculateEvent(db(), eventRef.id, new Date(clock.now()));
    await offerOnwardNow(db(), eventRef.id);
    return {keptId: keepId, moved: outcome.moved, matched: outcome.kept};
  });
});

