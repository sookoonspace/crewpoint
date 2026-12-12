/**
 * cancelEvent (Spec #321 Req 35; L36; #333; owner decision Dec 12, 2026):
 * the Owner (`event.transfer`) cancels an event. The event becomes `ended`
 * with `cancelled: {at, by}`, so registration closes and nothing is
 * offered; every registration still in (submitted, pending, waitlisted,
 * draft, or a group added by hand) is cancelled with `cancelReason:
 * eventCancelled`, each in its own transaction, and one that paid fee
 * money gets a full refund request, so every group's refund due shows on
 * Finance's Refund due list. Open payment pages are closed. Each family's
 * contact is emailed `eventCancelled` (no amounts). Nothing is refunded:
 * "Refund everyone" is 2B-2. Membership is left alone, so people still see
 * the event and their registration.
 *
 * Running it again finishes what a stopped run left and emails only the
 * registrations it cancels itself. Refusals: `wrongStatus` (archived).
 * Returns `{cancelled, refundsDue}`.
 */
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {logger} from "firebase-functions";
import {withStructuredLogs} from "../utils/logging";
import {requirePermission} from "../events/members";
import {clock} from "../utils/clock";
import {hostingDomain} from "../account/signInLink";
import {enqueueEmail} from "../mail/outbox";
import {readMoneyContext, writeMoney} from "../money/record";
import {readCardPayments, requestOnCancel} from "../money/refunds";
import {closePage} from "../money/checkout";
import {moneyAccountRef} from "../money/stripeAccount";
import {moneyOf} from "../money/moneyOf";
import {contactEmail} from "./contact";
import {registrationOf} from "./registrationSettings";

const db = () => getFirestore();
type Ref = FirebaseFirestore.DocumentReference;

/** Registration statuses a cancelled event cancels. */
const STILL_IN = ["submitted", "pending", "waitlisted", "draft", "added"];
const AT_ONCE = 10;

/** Cancels one registration for a cancelled event; whether it did, and its refund request. */
async function cancelOne(eventRef: Ref, registrationId: string, uid: string, at: number) {
  return db().runTransaction(async (tx) => {
    const read = await readMoneyContext(tx, eventRef, registrationId);
    if (!read || !STILL_IN.includes(read.ctx.registrationStatus)) return null;
    const [people, cardPayments, event] = await Promise.all([
      tx.get(eventRef.collection("participants").where("registrationId", "==", registrationId)),
      read.ctx.money ? readCardPayments(tx, eventRef, registrationId) : Promise.resolve([]),
      tx.get(eventRef),
    ]);
    const now = FieldValue.serverTimestamp();
    const from = read.ctx.registrationStatus;
    tx.update(read.ctx.regRef, {
      status: "cancelled", cancelReason: "eventCancelled", waitlistPosition: null, offer: null, updatedAt: now,
    });
    if (read.ctx.group && from !== "added") {
      tx.update(read.ctx.group.ref, {registrationStatus: "cancelled", updatedAt: now});
    }
    people.docs.forEach((p) => tx.update(p.ref, {registrationStatus: "cancelled", updatedAt: now}));
    tx.set(read.ctx.regRef.collection("changes").doc(), {
      at: now, by: uid, action: "cancelled", status: "cancelled", reason: "eventCancelled", from,
    });
    let request: number | null = null;
    if (read.ctx.money) {
      read.ctx.registrationStatus = "cancelled";
      const change = requestOnCancel(read.ctx, {
        by: "committee", uid, at, policy: moneyOf(event.data() ?? {}).refundPolicy, cardPayments,
      });
      writeMoney(tx, read.ctx, {...(change ?? {}), ...(read.ctx.money.checkout ? {checkout: FieldValue.delete()} : {})});
      if (change) {
        request = change.refundRequest.amount;
        tx.set(read.ctx.regRef.collection("changes").doc(), {
          at: now, by: uid, action: "refundRequested", reason: "eventCancelled",
        });
      }
    }
    return {registrationId, registration: read.registration, request, checkout: read.ctx.money?.checkout ?? null, from};
  });
}

export const cancelEvent = onCall({timeoutSeconds: 540, memory: "512MiB"}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const data = (request.data ?? {}) as {eventId?: unknown};
  const eventId = typeof data.eventId === "string" ? data.eventId : "";
  if (!eventId) throw new HttpsError("invalid-argument", "eventId is required.");
  return withStructuredLogs({op: "cancelEvent", uid, args: {eventId}}, async () => {
    const eventRef = db().collection("events").doc(eventId);
    const at = clock.now();
    const event = await db().runTransaction(async (tx) => {
      const doc = await tx.get(eventRef);
      if (!doc.exists) throw new HttpsError("not-found", "We couldn't find this event.");
      const e = doc.data()!;
      await requirePermission(tx, eventRef, e, uid, "event.transfer", "Only the Owner can cancel the event.");
      if (e.status === "archived") {
        throw new HttpsError("failed-precondition", "An archived event can't be cancelled.", {reason: "wrongStatus"});
      }
      if (!e.cancelled) {
        tx.update(eventRef, {
          status: "ended", cancelled: {at, by: uid}, statusSetAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        });
      }
      return e;
    });

    const regs = await eventRef.collection("registrations").where("status", "in", STILL_IN).get();
    const done: NonNullable<Awaited<ReturnType<typeof cancelOne>>>[] = [];
    const ids = regs.docs.map((d) => d.id);
    for (let i = 0; i < ids.length; i += AT_ONCE) {
      const results = await Promise.all(ids.slice(i, i + AT_ONCE).map((id) => cancelOne(eventRef, id, uid, at)));
      done.push(...results.filter((r): r is NonNullable<typeof r> => r !== null));
    }
    // No places are held for a cancelled event.
    await eventRef.collection("registrationTally").doc("current")
      .set({placesUsed: 0, offers: [], updatedAt: FieldValue.serverTimestamp()}, {merge: true});

    // Open payment pages close, so nobody pays for a cancelled event.
    const pages = done.filter((d) => d.checkout?.sessionId);
    if (pages.length) {
      const account = (await moneyAccountRef(eventRef).get()).data();
      for (const d of pages) {
        if (typeof account?.accountId !== "string") break;
        await closePage(eventRef, d.checkout, account.accountId).catch((e) =>
          logger.warn("cancelEvent: could not close a payment page", {error: String(e)}));
      }
    }

    // Families hear that it's cancelled; drafts and groups added by hand have no contact to tell.
    const slug = registrationOf(event).slug;
    const link = slug ? `https://${hostingDomain()}/e/${slug}/registration` : `https://${hostingDomain()}/`;
    for (const d of done) {
      if (d.from === "draft" || d.from === "added") continue;
      const to = await contactEmail(eventRef, d.registration, d.registrationId).catch(() => null);
      if (!to) continue;
      await enqueueEmail(db(), {
        to, uid: d.registration.contactUid ?? null, eventId, template: "eventCancelled", push: true, deepLink: link,
        data: {eventTitle: String(event.title ?? ""), link},
      });
    }
    return {cancelled: done.length, refundsDue: done.filter((d) => (d.request ?? 0) > 0).length};
  });
});
