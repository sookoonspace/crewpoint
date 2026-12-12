import {onCall, HttpsError} from "firebase-functions/v2/https";
import {AggregateField, FieldValue, getFirestore, Timestamp} from "firebase-admin/firestore";
import {withStructuredLogs} from "../utils/logging";
import {enqueueEmail} from "../mail/outbox";
import {hostingDomain} from "../account/signInLink";
import {readPermissions, requirePermission} from "../events/members";
import {registrationOf} from "./registrationSettings";
import {applyRegistrationMembership} from "./membership";
import {offerOnwardNow} from "./offers";
import {loadWaivers} from "./waiverAcceptance";
import {adjustmentsOf, feeAtNewPrices, moneyDoc, sameFee, storedFeeOf} from "../money/fees";
import {addedRegistrationId, feePeopleOf} from "../money/groupFees";
import {moneyOf} from "../money/moneyOf";
import {moneyTallyRef} from "../money/record";
import {hasPrices} from "../money/settings";
import {clock} from "../utils/clock";
import {contactEmail} from "./contact";
import {refundRequestView, reportViews} from "../money/reports";
import {readCardPayments} from "../money/refunds";
import {confirmationTemplate} from "../money/checkout";

/**
 * The committee's registration tools (Spec #233 Req 4, 4a, 37, 52, 64,
 * 66; #249), all with `registrations.manage`: the Registration summary,
 * approve, waitlist and reinstate (cancelling is `cancelRegistration` by
 * `registrationId`), resending a confirmation, the closing reminder, and a
 * group's registration details. Every action works at any time, after the
 * deadline too, and going over capacity needs `confirmOverCapacity`.
 */

const db = () => getFirestore();
type Data = FirebaseFirestore.DocumentData;
type Ref = FirebaseFirestore.DocumentReference;
const millis = (v: unknown): number | null => (v instanceof Timestamp ? v.toMillis() : null);

const STATUSES = ["submitted", "pending", "waitlisted", "cancelled", "draft"] as const;

async function managed(uid: string | undefined, eventId: unknown) {
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  if (typeof eventId !== "string" || !eventId) throw new HttpsError("invalid-argument", "eventId is required.");
  const eventRef = db().collection("events").doc(eventId);
  const eventDoc = await eventRef.get();
  if (!eventDoc.exists) throw new HttpsError("not-found", "We couldn't find this event.");
  const event = eventDoc.data()!;
  const held = await requirePermission(null, eventRef, event, uid, "registrations.manage",
    "You don't have permission to manage registrations.");
  return {eventRef, event, held};
}

/**
 * The summary and a group's registration open with `registrations.manage`
 * or money.read (Spec #321 Req 46, #327), so Finance reaches them; money
 * comes back only with money.read.
 */
async function managedOrFinance(uid: string | undefined, eventId: unknown) {
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  if (typeof eventId !== "string" || !eventId) throw new HttpsError("invalid-argument", "eventId is required.");
  const eventRef = db().collection("events").doc(eventId);
  const eventDoc = await eventRef.get();
  if (!eventDoc.exists) throw new HttpsError("not-found", "We couldn't find this event.");
  const event = eventDoc.data()!;
  const held = await readPermissions(null, eventRef, event, uid);
  if (!held.includes("registrations.manage") && !held.includes("money.read")) {
    throw new HttpsError("permission-denied", "You don't have permission to see registrations.");
  }
  return {eventRef, event, held, money: held.includes("money.read")};
}

/**
 * getRegistrationSummary — the Registration summary (Req 64, 4a): groups
 * and people by status (drafts as groups only: they have no people yet),
 * capacity, places used and held, the deadline and the link name.
 */
export const getRegistrationSummary = onCall({timeoutSeconds: 60}, async (request) => {
  const uid = request.auth?.uid;
  return withStructuredLogs({op: "getRegistrationSummary", uid: uid ?? null, args: {eventId: request.data?.eventId}}, async () => {
    const {eventRef, event, money} = await managedOrFinance(uid, request.data?.eventId);
    const registrations = eventRef.collection("registrations");
    // Drafts have no size yet, and a sum would leave them out of the count,
    // so they are only counted.
    const counts = await Promise.all(STATUSES.map((status) => status === "draft" ?
      registrations.where("status", "==", status).aggregate({groups: AggregateField.count()}).get() :
      registrations.where("status", "==", status)
        .aggregate({groups: AggregateField.count(), people: AggregateField.sum("size")}).get()));
    const byStatus = Object.fromEntries(STATUSES.map((status, i) => {
      const d = counts[i].data() as {groups: number; people?: number};
      return [status, {groups: d.groups, people: status === "draft" ? null : Number(d.people ?? 0)}];
    }));
    const [tallyDoc, moneyTally] = await Promise.all([
      eventRef.collection("registrationTally").doc("current").get(),
      money ? moneyTallyRef(eventRef).get() : Promise.resolve(null),
    ]);
    const tally = tallyDoc.data() ?? {};
    const settings = registrationOf(event);
    const priced = hasPrices(moneyOf(event));
    return {
      // The money line (Req 46), only with money.read and prices or money.
      money: money && (priced || moneyTally?.exists) ? moneyLine(event, moneyTally?.data()) : null,
      byStatus,
      capacity: typeof event.capacity === "number" ? event.capacity : null,
      placesUsed: typeof tally.placesUsed === "number" ? tally.placesUsed : 0,
      held: Array.isArray(tally.offers) ? tally.offers.reduce((n: number, o: {size?: number}) => n + (o.size ?? 0), 0) : 0,
      deadline: settings.deadline,
      review: settings.review,
      slug: settings.slug,
      timeZone: typeof event.timeZone === "string" ? event.timeZone : "UTC",
    };
  });
});

type Action = "approve" | "waitlist" | "reinstate";
const ALLOWED_FROM: Record<Action, string[]> = {
  approve: ["pending"],
  waitlist: ["submitted", "pending"],
  reinstate: ["cancelled", "waitlisted"],
};

/**
 * manageRegistration — `registrations.manage` changes a registration's
 * status at any time (Req 37):
 * - `approve`: pending to submitted (its places are already counted);
 * - `waitlist`: submitted or pending to waitlisted, at the end of the
 *   queue, freeing its places and taking back what registering gave;
 * - `reinstate`: cancelled or waitlisted to submitted, taking places and
 *   giving membership; a waitlisted group's open offer is used up.
 * Taking places beyond capacity is refused with `overCapacity` (and how
 * many over) unless `confirmOverCapacity` is true. Each change is logged.
 */
export const manageRegistration = onCall({timeoutSeconds: 60}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Record<string, unknown>;
  const action = data.action as Action;
  const registrationId = typeof data.registrationId === "string" ? data.registrationId : "";
  if (!ALLOWED_FROM[action] || !registrationId) {
    throw new HttpsError("invalid-argument", "registrationId and action are required.");
  }
  const confirm = data.confirmOverCapacity === true;
  return withStructuredLogs({op: "manageRegistration", uid: uid ?? null, args: {eventId: data.eventId, registrationId, action}}, async () => {
    const {eventRef} = await managed(uid, data.eventId);
    const outcome = await db().runTransaction(async (tx) => {
      const tallyRef = eventRef.collection("registrationTally").doc("current");
      const regRef = eventRef.collection("registrations").doc(registrationId);
      const [eventDoc, tally, reg] = await Promise.all([tx.get(eventRef), tx.get(tallyRef), tx.get(regRef)]);
      const event = eventDoc.data()!;
      if (!reg.exists) throw new HttpsError("not-found", "We couldn't find this registration.");
      const r = reg.data()!;
      if (!ALLOWED_FROM[action].includes(r.status)) {
        throw new HttpsError("failed-precondition", `A ${r.status} registration can't be changed that way.`,
          {reason: "wrongStatus", status: r.status});
      }
      const groupRef = eventRef.collection("groups").doc(String(r.groupId));
      const [people, group] = await Promise.all([
        tx.get(eventRef.collection("participants").where("registrationId", "==", registrationId)),
        tx.get(groupRef),
      ]);
      const membership = await applyRegistrationMembership.read(tx, eventRef, regRef, {
        event, groupId: groupRef.id, adults: group.data()?.adultUids ?? [], contactUid: r.contactUid,
      });
      const t = tally.data() ?? {};
      const used = typeof t.placesUsed === "number" ? t.placesUsed : 0;
      const offers: Array<{registrationId: string; size: number}> = Array.isArray(t.offers) ? t.offers : [];
      const size = people.size;
      const now = FieldValue.serverTimestamp();
      let status: string;
      const regUpdate: Record<string, unknown> = {updatedAt: now};
      const tallyUpdate: Record<string, unknown> = {updatedAt: now};
      if (action === "approve") {
        status = "submitted";
      } else if (action === "waitlist") {
        status = "waitlisted";
        const next = typeof t.nextWaitlist === "number" ? t.nextWaitlist : 1;
        regUpdate.waitlistPosition = next;
        tallyUpdate.nextWaitlist = next + 1;
        tallyUpdate.placesUsed = Math.max(0, used - size);
      } else {
        status = "submitted";
        const rest = offers.filter((o) => o.registrationId !== registrationId);
        const held = rest.reduce((n, o) => n + (o.size ?? 0), 0);
        const capacity = typeof event.capacity === "number" ? event.capacity : null;
        const over = capacity === null ? 0 : used + held + size - capacity;
        if (over > 0 && !confirm) {
          throw new HttpsError("failed-precondition", `This takes the event ${over} over capacity.`,
            {reason: "overCapacity", over});
        }
        tallyUpdate.placesUsed = used + size;
        tallyUpdate.offers = rest;
        regUpdate.waitlistPosition = null;
        regUpdate.cancelReason = null;
        regUpdate.offer = null;
      }
      regUpdate.status = status;
      tx.update(regRef, regUpdate);
      tx.set(tallyRef, tallyUpdate, {merge: true});
      if (group.exists) tx.update(groupRef, {registrationStatus: status, updatedAt: now});
      people.docs.forEach((p) => tx.update(p.ref, {registrationStatus: status, updatedAt: now}));
      tx.set(regRef.collection("changes").doc(), {
        at: now, by: uid, action: action === "approve" ? "approved" : action === "waitlist" ? "waitlisted" : "reinstated",
        status, from: r.status, ...(action === "reinstate" && confirm ? {overCapacity: true} : {}),
      });
      applyRegistrationMembership.write(tx, membership, status === "submitted" ? "submitted" : "cancelled");
      return {status, freed: action === "waitlist"};
    });
    if (outcome.freed) await offerOnwardNow(db(), eventRef.id);
    if (outcome.status === "submitted") await sendConfirmation(eventRef, registrationId);
    return {status: outcome.status};
  });
});

/** Queues the confirmation (or the waitlist number) for a registration. */
async function sendConfirmation(eventRef: Ref, registrationId: string): Promise<boolean> {
  const [eventDoc, regDoc, people] = await Promise.all([
    eventRef.get(),
    eventRef.collection("registrations").doc(registrationId).get(),
    eventRef.collection("participants").where("registrationId", "==", registrationId).get(),
  ]);
  const reg = regDoc.data();
  if (!reg) return false;
  const to = await contactEmail(eventRef, reg, registrationId);
  if (!to) return false;
  const event = eventDoc.data() ?? {};
  await enqueueEmail(db(), {
    to, uid: reg.contactUid ?? null, eventId: eventRef.id,
    template: reg.status === "waitlisted" ? "registrationWaitlisted" :
      await confirmationTemplate(eventRef, registrationId, event),
    data: {
      eventTitle: String(event.title ?? ""),
      people: people.docs.map((p) => `• ${String(p.data().name ?? "")}`).join("\n"),
      position: String(reg.waitlistPosition ?? ""),
      link: `https://${hostingDomain()}/e/${registrationOf(event).slug}/registration`,
    },
  });
  return true;
}

/**
 * resendConfirmation — sends a submitted or pending registration's
 * confirmation, or a waitlisted one's number, again (Req 66). Refused for
 * drafts and cancelled registrations (`wrongStatus`), and with
 * `noContact` when there is no address to send to.
 */
export const resendConfirmation = onCall({timeoutSeconds: 60}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Record<string, unknown>;
  return withStructuredLogs({op: "resendConfirmation", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const {eventRef} = await managed(uid, data.eventId);
    const registrationId = typeof data.registrationId === "string" ? data.registrationId : "";
    const reg = (await eventRef.collection("registrations").doc(registrationId).get()).data();
    if (!reg) throw new HttpsError("not-found", "We couldn't find this registration.");
    if (!["submitted", "pending", "waitlisted"].includes(reg.status)) {
      throw new HttpsError("failed-precondition", "Only a sent registration has a confirmation.", {reason: "wrongStatus"});
    }
    if (!(await sendConfirmation(eventRef, registrationId))) {
      throw new HttpsError("failed-precondition", "There's no email address to send to.", {reason: "noContact"});
    }
    return {sent: true};
  });
});

/**
 * sendClosingReminder — the closing reminder `registrations.manage` sends
 * by hand (Req 52): one email to the contact of each draft not yet sent,
 * with the deadline in the event's zone and a link to finish. Cancelled
 * and sent registrations get nothing (B-16). Returns how many were sent.
 */
export const sendClosingReminder = onCall({timeoutSeconds: 300}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Record<string, unknown>;
  return withStructuredLogs({op: "sendClosingReminder", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const {eventRef, event} = await managed(uid, data.eventId);
    const settings = registrationOf(event);
    const zone = typeof event.timeZone === "string" ? event.timeZone : "UTC";
    const closes = settings.deadline === null ? "" : new Intl.DateTimeFormat("en-US", {
      timeZone: zone, weekday: "short", month: "short", day: "numeric", hour: "numeric", minute: "2-digit",
      timeZoneName: "short",
    }).format(new Date(settings.deadline));
    const drafts = await eventRef.collection("registrations").where("status", "==", "draft").get();
    let sent = 0;
    for (const d of drafts.docs) {
      const to = await contactEmail(eventRef, d.data(), d.id);
      if (!to) continue;
      await enqueueEmail(db(), {
        to, uid: d.data().contactUid ?? null, eventId: eventRef.id, template: "registrationClosing",
        data: {
          eventTitle: String(event.title ?? ""), closes,
          link: `https://${hostingDomain()}/e/${settings.slug}/register`,
        },
      });
      sent++;
    }
    return {sent};
  });
});

/**
 * getGroupRegistration — a group's registration for its detail (Req 66):
 * status, number, open offer, when sent, the change log (newest first, at
 * most 50), the contact and linked adults by name (the contact's email
 * only with `participants.readPrivate`), and each person's waivers with
 * the version accepted, when and as whom. Null `registration` for a group
 * added by hand or by import.
 */
export const getGroupRegistration = onCall({timeoutSeconds: 60}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Record<string, unknown>;
  return withStructuredLogs({op: "getGroupRegistration", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    const {eventRef, event, money} = await managedOrFinance(uid, data.eventId);
    const groupId = typeof data.groupId === "string" ? data.groupId : "";
    const group = await eventRef.collection("groups").doc(groupId).get();
    if (!group.exists) throw new HttpsError("not-found", "We couldn't find this group.");
    const registrationId = group.data()!.registrationId;
    // A group added by hand keeps its money on its quiet registration.
    const moneyFor = typeof registrationId === "string" ? registrationId : addedRegistrationId(groupId);
    const moneyView = money ? await groupMoney(eventRef, event, groupId, moneyFor) : null;
    if (typeof registrationId !== "string") return {registration: null, money: moneyView};
    const regRef = eventRef.collection("registrations").doc(registrationId);
    const [reg, changes, people, waivers, held] = await Promise.all([
      regRef.get(),
      regRef.collection("changes").orderBy("at", "desc").limit(50).get(),
      eventRef.collection("participants").where("registrationId", "==", registrationId).get(),
      loadWaivers(eventRef),
      readPermissions(null, eventRef, event, uid!),
    ]);
    const r = reg.data() ?? {};
    const adults: string[] = group.data()!.adultUids ?? [];
    // Everyone named: the contact, the linked adults and whoever changed the
    // registration (committee members too), so the log shows names, not IDs.
    const authors = changes.docs.map((c) => c.data().by);
    const uids = [...new Set([r.contactUid, ...adults, ...authors]
      .filter((u): u is string => typeof u === "string" && u !== "" && u !== "system"))];
    const profiles = uids.length ?
      await db().getAll(...uids.map((u) => eventRef.collection("profiles").doc(u))) : [];
    const nameOf = new Map(profiles.map((p) => [p.id, String(p.data()?.displayName ?? "")]));
    const waiverDocs = people.empty ? [] :
      await db().getAll(...people.docs.map((p) => p.ref.collection("private").doc("waivers")));
    const titles = new Map(waivers.map((w) => [w.id, w.title]));
    return {
      registration: {
        registrationId,
        status: r.status,
        waitlistPosition: r.waitlistPosition ?? null,
        offerExpiresAt: typeof r.offer?.expiresAt === "number" ? r.offer.expiresAt : null,
        submittedAt: millis(r.submittedAt),
        cancelReason: r.cancelReason ?? null,
        mergedInto: r.mergedInto ?? null,
        // Registrations it may duplicate (#250), for the Compare link.
        duplicateOf: Array.isArray(r.duplicateOf) ? r.duplicateOf : [],
        contact: r.contactUid ? {
          uid: r.contactUid, name: nameOf.get(r.contactUid) ?? "",
          email: held.includes("participants.readPrivate") ? await contactEmail(eventRef, r, registrationId) : null,
        } : null,
        linkedAdults: adults.map((u) => ({uid: u, name: nameOf.get(u) ?? ""})),
        changes: changes.docs.map((c) => ({
          at: millis(c.data().at), by: nameOf.get(c.data().by) ?? (c.data().by === "system" ? "" : String(c.data().by ?? "")),
          action: String(c.data().action ?? ""), changes: c.data().changes ?? [],
        })),
        people: people.docs.map((p, i) => {
          const accepted = (waiverDocs[i]?.data()?.accepted ?? {}) as Record<string, Data>;
          return {
            id: p.id, name: String(p.data().name ?? ""),
            missingWaivers: p.data().missingWaivers ?? [],
            waivers: Object.entries(accepted).map(([waiverId, a]) => ({
              waiverId, title: titles.get(waiverId) ?? {en: ""}, version: a.version ?? 1,
              at: millis(a.at), as: a.as ?? null,
            })),
          };
        }),
      },
      money: moneyView,
    };
  });
});

/** The summary's money line from `moneyTally/current` (Req 46). */
function moneyLine(event: Data, tally: Data | undefined) {
  const n = (v: unknown) => (typeof v === "number" ? v : 0);
  return {
    currency: typeof event.currency === "string" ? event.currency : "USD",
    billed: n(tally?.billed), paid: n(tally?.paid), pending: n(tally?.pending),
    outstanding: n(tally?.outstanding), refundDue: n(tally?.refundDue),
  };
}

/**
 * A group's money for its registration page (Req 46): the stored fee with
 * each person's name, Finance's adjustments, the figures and state, the
 * money history from the ledger (newest first, at most 50, authors by
 * name), what "Apply new prices" would make the fee, and the pending
 * Zelle and check reports (#328), the refund request and what can go back
 * to the card (#333). Null when the group has no money record.
 */
async function groupMoney(eventRef: Ref, event: Data, groupId: string, registrationId: string) {
  const regRef = eventRef.collection("registrations").doc(registrationId);
  const [moneySnap, people, ledger, reports, cardPayments] = await Promise.all([
    moneyDoc(regRef).get(),
    eventRef.collection("participants").where("groupId", "==", groupId).get(),
    eventRef.collection("ledger").where("registrationId", "==", registrationId).orderBy("at", "desc").limit(50).get(),
    reportViews(eventRef, registrationId),
    readCardPayments(null, eventRef, registrationId),
  ]);
  const m = moneySnap.data();
  const fee = storedFeeOf(m);
  if (!m || !fee) return null;
  const n = (v: unknown) => (typeof v === "number" ? v : 0);
  const names = new Map(people.docs.map((p) => [p.id, String(p.data().name ?? "")]));
  const authors = [...new Set([
    ...ledger.docs.map((d) => d.data().by),
    ...(Array.isArray(m.adjustments) ? m.adjustments.map((a: Data) => a.by) : []),
  ].filter((u): u is string => typeof u === "string" && u !== ""))];
  const profiles = authors.length ? await db().getAll(...authors.map((u) => eventRef.collection("profiles").doc(u))) : [];
  const nameOf = new Map(profiles.map((p) => [p.id, String(p.data()?.displayName ?? "")]));
  const prices = moneyOf(event).prices;
  const atNew = feeAtNewPrices({
    prices, people: feePeopleOf(people.docs), stored: fee, now: clock.now(),
    adjustments: adjustmentsOf(m), noFee: m.noFee === true,
  });
  return {
    registrationId,
    currency: typeof event.currency === "string" ? event.currency : "USD",
    fee: {
      ...fee,
      lines: fee.lines.map((l) => ({...l, name: names.get(l.personId) ?? ""})),
      addOns: fee.addOns.map((a) => ({...a, name: names.get(a.personId) ?? ""})),
    },
    adjustments: (Array.isArray(m.adjustments) ? m.adjustments : []).map((a: Data) => ({
      amount: n(a.amount), reason: String(a.reason ?? ""), by: nameOf.get(String(a.by)) ?? "", at: n(a.at),
    })),
    noFee: m.noFee === true,
    paid: n(m.paid), refunded: n(m.refunded), pending: n(m.pending),
    donation: {pledged: n(m.donation?.pledged), received: n(m.donation?.received)},
    balanceDue: n(m.balanceDue), amountToPay: n(m.amountToPay), outstanding: n(m.outstanding),
    refundDue: n(m.refundDue), status: typeof m.status === "string" ? m.status : null,
    history: ledger.docs.map((d) => {
      const e = d.data();
      return {
        id: d.id, kind: String(e.kind ?? ""), method: e.method ?? null, amount: n(e.amount),
        feePart: n(e.feePart), donationPart: n(e.donationPart), reference: e.reference ?? null,
        reason: e.reason ?? null, by: nameOf.get(String(e.by)) ?? "", at: millis(e.at),
        receiptNumber: typeof e.receiptNumber === "string" ? e.receiptNumber : null,
        ...(typeof e.noFee === "boolean" ? {noFee: e.noFee} : {}),
        ...(e.newPrices === true ? {newPrices: true} : {}),
      };
    }),
    atNewPrices: sameFee(fee, atNew) ? null : atNew.total,
    // Zelle and check reports waiting for Finance (#328).
    reports: reports.filter((r) => r.status === "pending"),
    // Refunds (#333): the cancellation's request, and what is left of the
    // card payments to refund to the card.
    refundRequest: refundRequestView(m.refundRequest),
    cardRefundable: cardPayments.reduce((s, p) => s + p.left, 0),
  };
}
