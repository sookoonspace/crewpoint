import {eventGujarati} from "../events/eventText";
import {ADDED} from "../money/groupFees";
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {Timestamp, getFirestore} from "firebase-admin/firestore";
import {withStructuredLogs} from "../utils/logging";
import {registrationOf} from "./registrationSettings";
import {eventBySlug, waiverList} from "./registrationForm";
import {LocalText} from "./settings";
import {clock} from "../utils/clock";
import {firstDayOf, inviteState, isInvitable} from "./adultInvites";
import {linkedGroupIds} from "./myGroups";
import {ownMoney} from "../money/reports";

const millis = (v: unknown): number | null => (v instanceof Timestamp ? v.toMillis() : null);

/**
 * The after-registration note a registration in [status] sees (Spec #233
 * Req 19; B-07, B-15): only `submitted` ones, and from `laterNoteFrom` the
 * replacement note when there is one.
 */
export function noteFor(
  status: string | null,
  settings: {afterNote: LocalText | null; laterNote: LocalText | null; laterNoteFrom: number | null},
  now = Date.now()
): LocalText | null {
  if (status !== "submitted") return null;
  if (settings.laterNote && settings.laterNoteFrom !== null && now >= settings.laterNoteFrom) {
    return settings.laterNote;
  }
  return settings.afterNote;
}

/**
 * getMyRegistration — "my registration" (`/e/:eventSlug/registration`;
 * Spec #233 Req 9, 19, 35; #242) for the signed-in contact or a linked
 * adult of the group, by the event's link name: its status and waitlist
 * number, the group's name and people (name and category only), and the
 * after-registration note for submitted groups. Still shown after the
 * deadline. Never the event's ID. Anyone else gets `registration: null`.
 */
export const getMyRegistration = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const data = (request.data ?? {}) as {slug?: unknown};
  return withStructuredLogs({op: "getMyRegistration", uid, args: {slug: data.slug}}, async () => {
    const {slug, ref} = await eventBySlug(data.slug);
    const [eventDoc, asContact, groupIds] = await Promise.all([
      ref.get(),
      ref.collection("registrations").where("contactUid", "==", uid).limit(1).get(),
      linkedGroupIds(null, ref, uid),
    ]);
    if (!eventDoc.exists) throw new HttpsError("not-found", "We couldn't find this event.");
    const event = eventDoc.data()!;
    const settings = registrationOf(event);
    if (settings.slug !== slug) throw new HttpsError("not-found", "We couldn't find this event.");

    // A draft (#243) is not sent yet: the form restores it.
    let found = asContact.docs.find((d) => d.data().status !== "draft");
    if (!found && groupIds.length > 0) {
      const asAdult = await ref.collection("registrations").where("groupId", "in", groupIds).limit(5).get();
      found = asAdult.docs.find((d) => d.data().status !== ADDED);
    }
    const base = {
      title: String(event.title ?? ""),
      gu: eventGujarati(event),
      timeZone: typeof event.timeZone === "string" ? event.timeZone : "UTC",
      startDate: millis(event.startDate),
      endDate: millis(event.endDate),
      dateOnly: event.dateOnly === true,
      deadline: settings.deadline,
      labels: event.labels ?? {},
    };
    if (!found) return {...base, registration: null, note: null};

    const r = found.data();
    const [group, people, invites] = await Promise.all([
      ref.collection("groups").doc(String(r.groupId)).get(),
      ref.collection("participants").where("registrationId", "==", found.id).get(),
      ref.collection("groupInvites").where("registrationId", "==", found.id).get(),
    ]);
    const sorted = people.docs
      .map((d) => ({id: d.id, ...d.data()}) as FirebaseFirestore.DocumentData)
      .sort((a, b) => millis(a.createdAt)! - millis(b.createdAt)! || String(a.name).localeCompare(String(b.name)));
    // Linked adults (#251): who is linked, who may be invited, and each
    // person's newest invite. Birth dates are read only to tell adults.
    const firstDay = firstDayOf({startDate: base.startDate, dateOnly: base.dateOnly, timeZone: base.timeZone});
    const details = await Promise.all(sorted.map((p) => p.isChild === true || typeof p.uid === "string" ?
      Promise.resolve(null) : ref.collection("participants").doc(p.id).collection("private").doc("details").get()));
    const now = clock.now();
    const newest = new Map<string, FirebaseFirestore.DocumentData>();
    for (const d of invites.docs) {
      const i = d.data();
      if (i.status === "pending" && (newest.get(i.participantId)?.expiresAt ?? -1) < i.expiresAt) newest.set(i.participantId, i);
    }
    const adultUids: string[] = [...new Set([r.contactUid, ...(group.data()?.adultUids ?? [])]
      .filter((u): u is string => typeof u === "string"))];
    const linkedName = new Map(sorted.filter((p) => typeof p.uid === "string").map((p) => [p.uid as string, String(p.name ?? "")]));
    const missingNames = adultUids.filter((u) => !linkedName.has(u));
    const profiles = missingNames.length ?
      await getFirestore().getAll(...missingNames.map((u) => ref.collection("profiles").doc(u))) : [];
    for (const p of profiles) linkedName.set(p.id, String(p.data()?.name ?? ""));
    return {
      ...base,
      registration: {
        status: r.status,
        waitlistPosition: r.waitlistPosition ?? null,
        submittedAt: millis(r.submittedAt),
        // An open waitlist offer (#248): until when the places are held.
        offerExpiresAt: r.status === "waitlisted" && typeof r.offer?.expiresAt === "number" ?
          r.offer.expiresAt : null,
        groupName: String(group.data()?.name ?? ""),
        // Each person's missing waivers (#246, W-06), to accept here.
        people: sorted.map((p, i) => {
          const invite = newest.get(p.id);
          const invitable = r.status !== "cancelled" && details[i] !== null &&
            isInvitable(p, details[i]!.data() ?? {}, firstDay);
          return {
            id: p.id, name: String(p.name ?? ""), categoryId: p.categoryId ?? null, isChild: p.isChild === true,
            missingWaivers: p.registrationStatus === "cancelled" ? [] : p.missingWaivers ?? [],
            linked: typeof p.uid === "string",
            invitable,
            invite: invitable && invite ? {
              method: invite.method, sentTo: invite.method === "email" ? invite.email : invite.phone,
              expiresAt: invite.expiresAt, expired: inviteState(invite, now) === "expired",
            } : null,
          };
        }),
        isContact: r.contactUid === uid,
        adults: adultUids.map((u) => ({uid: u, name: linkedName.get(u) ?? "", contact: u === r.contactUid, you: u === uid})),
      },
      waivers: settings.blocks.waivers ? await waiverList(ref) : [],
      // The family's own money (Spec #321 Req 45; #328): null without a fee.
      money: await ownMoney(ref, event, found.id, new Map(sorted.map((p) =>
        [p.id as string, {name: String(p.name ?? ""), categoryId: (p.categoryId as string | undefined) ?? null}]))),
      note: noteFor(r.status, settings),
    };
  });
});

/**
 * getMyWaitingRegistrations — the caller's registrations that are not
 * confirmed yet (#292): `waitlisted` (with the number and any open
 * offer's expiry) or `pending`, as their contact, for home, since they are
 * not members of those events yet and "My events" lists only those. Each
 * gives the event's ID (to leave out events home already lists), link
 * name, title and dates; ended and archived events are left out.
 */
export const getMyWaitingRegistrations = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  return withStructuredLogs({op: "getMyWaitingRegistrations", uid, args: {}}, async () => {
    const mine = await getFirestore().collectionGroup("registrations").where("contactUid", "==", uid).get();
    const waiting = mine.docs.filter((d) => ["waitlisted", "pending"].includes(d.data().status));
    const events = waiting.length === 0 ? [] :
      await getFirestore().getAll(...waiting.map((d) => d.ref.parent.parent!));
    const out = [];
    for (const [i, d] of waiting.entries()) {
      const event = events[i].data();
      if (!event || ["ended", "archived"].includes(String(event.status))) continue;
      const slug = registrationOf(event).slug;
      if (!slug) continue;
      const r = d.data();
      out.push({
        eventId: events[i].id,
        slug,
        title: String(event.title ?? ""),
        startDate: millis(event.startDate),
        endDate: millis(event.endDate),
        dateOnly: event.dateOnly === true,
        timeZone: typeof event.timeZone === "string" ? event.timeZone : "UTC",
        status: r.status,
        waitlistPosition: r.waitlistPosition ?? null,
        offerExpiresAt: r.status === "waitlisted" && typeof r.offer?.expiresAt === "number" ? r.offer.expiresAt : null,
      });
    }
    out.sort((a, b) => (a.startDate ?? Number.MAX_SAFE_INTEGER) - (b.startDate ?? Number.MAX_SAFE_INTEGER));
    return {registrations: out};
  });
});
