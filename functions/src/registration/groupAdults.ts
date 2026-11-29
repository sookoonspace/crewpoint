import {onCall, HttpsError} from "firebase-functions/v2/https";
import {FieldValue, Timestamp, getFirestore} from "firebase-admin/firestore";
import {getAuth} from "firebase-admin/auth";
import {clock} from "../utils/clock";
import {requireString, withStructuredLogs} from "../utils/logging";
import {enqueueEmail, normaliseEmail} from "../mail/outbox";
import {hostingDomain} from "../account/signInLink";
import {countryForTimeZone, normalisePhone} from "../participants/phone";
import {registrationOf} from "./registrationSettings";
import {eventBySlug} from "./registrationForm";
import {applyRegistrationMembership} from "./membership";
import {findMyRegistration} from "./myGroups";
import {INVITE_DAYS, firstDayOf, inviteMatches, inviteState, isInvitable} from "./adultInvites";

/**
 * Linked adults (Spec #233 Req 43-46, 52; #251). The contact, or any
 * linked adult (who can do everything the contact can, Req 44), invites
 * another adult of the group by email (emailed, N-02) or by phone (the
 * link comes back for the app to share; CrewPoint sends no SMS).
 * Signing in with that email or phone and opening the link
 * (`/e/{slug}/registration?invite={inviteId}`) makes them a linked adult:
 * in the group's `adultUids`, their person record linked (`uid`), and,
 * for a submitted registration, a member with the registration role and
 * the group's access, through the same membership helper as registering.
 * Only the contact removes a linked adult or hands the contact role to
 * one; a group always has exactly one contact. Refusals carry
 * `details.reason`.
 */

const db = () => getFirestore();
type Ref = FirebaseFirestore.DocumentReference;
type Data = FirebaseFirestore.DocumentData;

const invitesOf = (eventRef: Ref) => eventRef.collection("groupInvites");
const millis = (v: unknown): number | null => (v instanceof Timestamp ? v.toMillis() : null);
const refuse = (code: "failed-precondition" | "permission-denied" | "not-found" | "invalid-argument",
  message: string, reason: string): never => {
  throw new HttpsError(code, message, {reason});
};

function untilText(ms: number, timeZone: string, language: string): string {
  return new Intl.DateTimeFormat(language === "gu" ? "gu-IN" : "en-US", {
    timeZone, weekday: "short", month: "short", day: "numeric", year: "numeric",
  }).format(new Date(ms));
}

/** The event for [slug], refusing when it has ended or is archived. */
async function openEvent(tx: FirebaseFirestore.Transaction, ref: Ref, slug: string): Promise<Data> {
  const doc = await tx.get(ref);
  const event = doc.data();
  if (!event || registrationOf(event).slug !== slug) refuse("not-found", "We couldn't find this event.", "notFound");
  if (["ended", "archived"].includes(String(event!.status))) {
    refuse("failed-precondition", "This event has ended.", "closed");
  }
  return event!;
}

/** The caller's registration, refusing when there is none or it is cancelled. */
async function myRegistration(tx: FirebaseFirestore.Transaction, eventRef: Ref, uid: string) {
  const reg = await findMyRegistration(tx, eventRef, uid);
  if (!reg) return refuse("not-found", "You haven't registered for this event.", "notRegistered");
  if (reg.data()!.status === "cancelled") {
    refuse("failed-precondition", "This registration is cancelled.", "closed");
  }
  return reg;
}

/** As [myRegistration], for the contact only (Req 46). */
async function asContact(tx: FirebaseFirestore.Transaction, eventRef: Ref, uid: string) {
  const reg = await myRegistration(tx, eventRef, uid);
  if (reg.data()!.contactUid !== uid) {
    refuse("permission-denied", "Only the registration's contact can do this.", "notContact");
  }
  return reg;
}

/**
 * inviteGroupAdult — invites an adult of the caller's group (`participantId`)
 * by `email` or `phone` (Req 43, 45). Sending again replaces the earlier
 * invite for that person, so only the newest link works. Returns the link
 * and when it expires; an email invite is also emailed.
 */
export const inviteGroupAdult = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const data = (request.data ?? {}) as Record<string, unknown>;
  const participantId = requireString(data.participantId, "participantId");
  const byPhone = typeof data.phone === "string" && data.phone.trim() !== "";
  return withStructuredLogs({op: "inviteGroupAdult", uid, args: {slug: data.slug, participantId, byPhone}}, async () => {
    const {slug, ref: eventRef} = await eventBySlug(data.slug);
    const language = (await db().collection("users").doc(uid).get()).data()?.language === "gu" ? "gu" : "en";
    const now = clock.now();
    const result = await db().runTransaction(async (tx) => {
      const event = await openEvent(tx, eventRef, slug);
      const timeZone = typeof event.timeZone === "string" ? event.timeZone : "UTC";
      let address: {method: "email"; email: string} | {method: "phone"; phone: string};
      if (byPhone) {
        const phone = normalisePhone(String(data.phone), countryForTimeZone(timeZone));
        if (!phone) refuse("invalid-argument", "Please check the phone number.", "invalidPhone");
        address = {method: "phone", phone: phone!};
      } else {
        const email = normaliseEmail(data.email);
        if (!email) refuse("invalid-argument", "Please check the email address.", "invalidEmail");
        address = {method: "email", email: email!};
      }
      const reg = await myRegistration(tx, eventRef, uid);
      const personRef = eventRef.collection("participants").doc(participantId);
      const [person, details, earlier, group, inviter] = await Promise.all([
        tx.get(personRef),
        tx.get(personRef.collection("private").doc("details")),
        tx.get(invitesOf(eventRef).where("participantId", "==", participantId)),
        tx.get(eventRef.collection("groups").doc(String(reg.data()!.groupId))),
        tx.get(eventRef.collection("participants")
          .where("groupId", "==", String(reg.data()!.groupId)).where("uid", "==", uid).limit(1)),
      ]);
      const p = person.data();
      if (!p || p.registrationId !== reg.id) refuse("not-found", "This person isn't in your registration.", "notInGroup");
      if (typeof p!.uid === "string") refuse("failed-precondition", "This person already has an account linked.", "alreadyLinked");
      const firstDay = firstDayOf({startDate: millis(event.startDate), dateOnly: event.dateOnly === true, timeZone}, now);
      if (!isInvitable(p!, details.data() ?? {}, firstDay)) {
        refuse("failed-precondition", "Only adults can be invited.", "notAdult");
      }
      for (const d of earlier.docs) {
        if (d.data().status === "pending") tx.update(d.ref, {status: "replaced"});
      }
      const inviteRef = invitesOf(eventRef).doc();
      const expiresAt = now + INVITE_DAYS * 24 * 3600_000;
      tx.set(inviteRef, {
        registrationId: reg.id, groupId: reg.data()!.groupId, participantId, ...address,
        invitedBy: uid, createdAt: FieldValue.serverTimestamp(), expiresAt, status: "pending",
      });
      tx.set(reg.ref.collection("changes").doc(), {
        at: FieldValue.serverTimestamp(), by: uid, action: "adultInvited", participantId, method: address.method,
      });
      return {
        inviteId: inviteRef.id, expiresAt, address, timeZone,
        title: String(event.title ?? ""), groupName: String(group.data()?.name ?? ""),
        personName: String(p!.name ?? ""),
        inviterName: String(inviter.docs[0]?.data().name ?? request.auth?.token?.name ?? ""),
      };
    });
    const link = `https://${hostingDomain()}/e/${slug}/registration?invite=${result.inviteId}`;
    if (result.address.method === "email") {
      await enqueueEmail(db(), {
        to: result.address.email, language, eventId: eventRef.id, template: "groupInvite",
        data: {
          eventTitle: result.title, groupName: result.groupName, name: result.personName,
          inviterName: result.inviterName, link, until: untilText(result.expiresAt, result.timeZone, language),
        },
      });
    }
    return {inviteId: result.inviteId, link, expiresAt: result.expiresAt, method: result.address.method};
  });
});

/**
 * acceptGroupInvite — the signed-in person opens their invite (Req 43,
 * 45). It must be the newest for that person, unexpired, and sent to the
 * email or phone they signed in with. Opening it again is harmless.
 */
export const acceptGroupInvite = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const data = (request.data ?? {}) as Record<string, unknown>;
  const inviteId = requireString(data.inviteId, "inviteId");
  return withStructuredLogs({op: "acceptGroupInvite", uid, args: {slug: data.slug, inviteId}}, async () => {
    const {slug, ref: eventRef} = await eventBySlug(data.slug);
    return db().runTransaction(async (tx) => {
      const event = await openEvent(tx, eventRef, slug);
      const inviteRef = invitesOf(eventRef).doc(inviteId);
      const invite = (await tx.get(inviteRef)).data();
      if (!invite) return refuse("not-found", "We couldn't find this invite.", "inviteNotFound");
      const regRef = eventRef.collection("registrations").doc(String(invite.registrationId));
      const groupRef = eventRef.collection("groups").doc(String(invite.groupId));
      const personRef = eventRef.collection("participants").doc(String(invite.participantId));
      const [reg, group, person] = await Promise.all([tx.get(regRef), tx.get(groupRef), tx.get(personRef)]);
      const groupName = String(group.data()?.name ?? "");
      const state = inviteState(invite, clock.now());
      if (state === "accepted" && invite.acceptedBy === uid) return {groupName};
      if (state === "accepted" || state === "replaced") {
        refuse("failed-precondition", "This invite has already been used or replaced by a newer one.", "inviteUsed");
      }
      if (state === "expired") refuse("failed-precondition", "This invite has expired.", "inviteExpired");
      if (!inviteMatches(invite, request.auth?.token ?? {})) {
        refuse("permission-denied", "Please sign in with the email or phone this invite was sent to.", "inviteWrongAccount");
      }
      const r = reg.data();
      if (!r || r.status === "cancelled" || !group.exists) {
        refuse("failed-precondition", "This registration is cancelled.", "closed");
      }
      const p = person.data();
      if (!p || p.registrationId !== reg.id) refuse("not-found", "We couldn't find this invite.", "inviteNotFound");
      if (typeof p!.uid === "string" && p!.uid !== uid) {
        refuse("failed-precondition", "This invite has already been used or replaced by a newer one.", "inviteUsed");
      }
      // Membership for a submitted registration (Req 60), for this person only.
      const plan = r!.status === "submitted" ?
        await applyRegistrationMembership.read(tx, eventRef, regRef,
          {event, groupId: groupRef.id, adults: [uid], contactUid: uid, contactParticipantId: personRef.id}) :
        null;

      tx.update(personRef, {uid, updatedAt: FieldValue.serverTimestamp()});
      tx.set(personRef.collection("private").doc("details"),
        invite.method === "email" ? {email: invite.email} : {phone: invite.phone}, {merge: true});
      tx.update(groupRef, {adultUids: FieldValue.arrayUnion(uid), updatedAt: FieldValue.serverTimestamp()});
      if (plan) applyRegistrationMembership.write(tx, plan, "submitted");
      tx.update(inviteRef, {status: "accepted", acceptedBy: uid, acceptedAt: FieldValue.serverTimestamp()});
      tx.set(regRef.collection("changes").doc(), {
        at: FieldValue.serverTimestamp(), by: uid, action: "adultLinked", participantId: personRef.id,
      });
      return {groupName};
    });
  });
});

/** The linked adult [target] in the contact's group, with their person record. */
async function linkedAdult(tx: FirebaseFirestore.Transaction, eventRef: Ref, reg: FirebaseFirestore.DocumentSnapshot,
  target: string) {
  const groupRef = eventRef.collection("groups").doc(String(reg.data()!.groupId));
  const [group, person] = await Promise.all([
    tx.get(groupRef),
    tx.get(eventRef.collection("participants").where("groupId", "==", groupRef.id).where("uid", "==", target).limit(1)),
  ]);
  const adults: string[] = group.data()?.adultUids ?? [];
  if (!adults.includes(target)) refuse("not-found", "This person isn't linked to your registration.", "notLinked");
  return {groupRef, person: person.docs[0] ?? null};
}

/**
 * removeGroupAdult — the contact unlinks another adult (`uid`) of their
 * group (Req 46). Their person record stays in the group; their account
 * no longer reaches it, and what registering gave them is taken back.
 */
export const removeGroupAdult = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const data = (request.data ?? {}) as Record<string, unknown>;
  const target = requireString(data.uid, "uid");
  return withStructuredLogs({op: "removeGroupAdult", uid, args: {slug: data.slug, target}}, async () => {
    const {slug, ref: eventRef} = await eventBySlug(data.slug);
    await db().runTransaction(async (tx) => {
      const event = await openEvent(tx, eventRef, slug);
      const reg = await asContact(tx, eventRef, uid);
      if (target === uid) refuse("failed-precondition", "Hand the contact role to someone else first.", "isContact");
      const {groupRef, person} = await linkedAdult(tx, eventRef, reg, target);
      const plan = reg.data()!.status === "submitted" ?
        await applyRegistrationMembership.read(tx, eventRef, reg.ref,
          {event, groupId: groupRef.id, adults: [target], contactUid: target}) :
        null;
      tx.update(groupRef, {adultUids: FieldValue.arrayRemove(target), updatedAt: FieldValue.serverTimestamp()});
      if (person) tx.update(person.ref, {uid: FieldValue.delete(), updatedAt: FieldValue.serverTimestamp()});
      if (plan) applyRegistrationMembership.write(tx, plan, "cancelled");
      tx.set(reg.ref.collection("changes").doc(), {
        at: FieldValue.serverTimestamp(), by: uid, action: "adultRemoved", participantId: person?.id ?? null,
      });
    });
    return {success: true};
  });
});

/**
 * handOverContact — the contact makes another linked adult (`uid`) the
 * contact (Req 46). Both stay linked adults; confirmations and offers go
 * to the new contact, at the email on their record, or else their
 * account's verified email.
 */
export const handOverContact = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const data = (request.data ?? {}) as Record<string, unknown>;
  const target = requireString(data.uid, "uid");
  return withStructuredLogs({op: "handOverContact", uid, args: {slug: data.slug, target}}, async () => {
    const {slug, ref: eventRef} = await eventBySlug(data.slug);
    const account = await getAuth().getUser(target).catch(() => null);
    const accountEmail = account?.emailVerified ? normaliseEmail(account.email) : null;
    await db().runTransaction(async (tx) => {
      await openEvent(tx, eventRef, slug);
      const reg = await asContact(tx, eventRef, uid);
      if (target === uid) refuse("failed-precondition", "You're already the contact.", "isContact");
      const {person} = await linkedAdult(tx, eventRef, reg, target);
      if (!person || person.data().isChild === true) {
        refuse("failed-precondition", "Only a linked adult can be the contact.", "notLinked");
      }
      const detailsRef = person!.ref.collection("private").doc("details");
      const details = (await tx.get(detailsRef)).data() ?? {};
      if (!normaliseEmail(details.email) && accountEmail) tx.set(detailsRef, {email: accountEmail}, {merge: true});
      tx.update(reg.ref, {contactUid: target, updatedAt: FieldValue.serverTimestamp()});
      tx.set(reg.ref.collection("changes").doc(), {
        at: FieldValue.serverTimestamp(), by: uid, action: "contactChanged", participantId: person!.id,
      });
    });
    return {success: true};
  });
});
