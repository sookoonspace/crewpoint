import {onCall, HttpsError} from "firebase-functions/v2/https";
import {FieldValue, getFirestore, Timestamp} from "firebase-admin/firestore";
import {withStructuredLogs, requireString} from "../utils/logging";
import {requirePermission} from "../events/members";
import {enqueueEmail, normaliseEmail} from "../mail/outbox";
import {registrationOf} from "./registrationSettings";
import {ensureLink, rsvpLinkUrl, secret, tokenWith} from "./rsvpLinks";
import {deliveryState} from "./rsvp";

/**
 * Getting personal links to guests (Spec #233 Req 13b, 50, 52; #253).
 *
 * `registrations.manage` makes links for every invited group at once
 * (`createRsvpLinks`), lists them with their delivery state for the
 * Registration summary and the CSV export (`listRsvpLinks`), emails the
 * invitation to one group or to every group not yet sent one
 * (`sendRsvpInvitations`), and reminds parties that haven't answered
 * (`remindRsvp`). A group's email addresses are the ones in its invited
 * people's private details. Queuing an invitation or reminder stamps the
 * link's `sentAt`, so its state moves from Not sent to Sent; opening and
 * answering move it on. CrewPoint sends no SMS: texts go from the
 * organizer's own phone through the share sheet.
 */

const db = () => getFirestore();
type Data = FirebaseFirestore.DocumentData;
type Ref = FirebaseFirestore.DocumentReference;
type Doc = FirebaseFirestore.QueryDocumentSnapshot;

const millis = (v: unknown): number | null => (v instanceof Timestamp ? v.toMillis() : null);

async function managed(uid: string | undefined, rawEventId: unknown) {
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const eventId = requireString(rawEventId, "eventId");
  const eventRef = db().collection("events").doc(eventId);
  const eventDoc = await eventRef.get();
  if (!eventDoc.exists) throw new HttpsError("not-found", "We couldn't find this event.");
  const event = eventDoc.data()!;
  const held = await requirePermission(null, eventRef, event, uid, "registrations.manage",
    "You don't have permission to manage registrations.");
  return {eventRef, event, held, uid};
}

/** The language a guest with no account gets: the event's first. */
export function guestLanguage(event: Data): "en" | "gu" {
  return Array.isArray(event.languages) && event.languages[0] === "gu" ? "gu" : "en";
}

/** The event's date for an email, in its zone, or the "to be announced" words. */
export function eventDateText(event: Data, language: "en" | "gu"): string {
  const start = event.startDate instanceof Timestamp ? event.startDate.toDate() : null;
  if (!start) return language === "gu" ? "હવે જાહેર થશે" : "To be announced";
  const timeZone = event.dateOnly === true || typeof event.timeZone !== "string" ? "UTC" : event.timeZone;
  return new Intl.DateTimeFormat(language === "gu" ? "gu-IN" : "en-US", {
    timeZone, weekday: "long", month: "long", day: "numeric", year: "numeric",
  }).format(start);
}

/** Who a group's link goes to: its invited people's emails and phones. */
interface Contact {
  name: string;
  emails: string[];
  phone: string | null;
}

/**
 * Each group's contact, from its invited people (not extra guests, not
 * cancelled), adults first: the first with an email or phone names it,
 * and every distinct email is a recipient (a family usually shares one).
 */
async function contactsOf(eventRef: Ref, groupIds: Set<string>): Promise<Map<string, Contact>> {
  const out = new Map<string, Contact>();
  if (groupIds.size === 0) return out;
  const people = (await eventRef.collection("participants").get()).docs.filter((d) => {
    const p = d.data();
    return groupIds.has(String(p.groupId)) && p.status !== "cancelled" && typeof p.guestOf !== "string";
  });
  const refs = people.map((d) => d.ref.collection("private").doc("details"));
  const privates = refs.length === 0 ? [] : await db().getAll(...refs);
  const rows = people.map((d, i) => ({doc: d, details: privates[i].data() ?? {}}))
    .sort((a, b) => Number(a.doc.data().isChild === true) - Number(b.doc.data().isChild === true) ||
      String(a.doc.data().sortName ?? "").localeCompare(String(b.doc.data().sortName ?? "")));
  for (const {doc, details} of rows) {
    const groupId = String(doc.data().groupId);
    const contact = out.get(groupId) ?? {name: "", emails: [], phone: null};
    const email = normaliseEmail(details.email);
    const phone = typeof details.phone === "string" && details.phone ? details.phone : null;
    if (!contact.name && (email || phone)) contact.name = String(doc.data().name ?? "");
    if (email && !contact.emails.includes(email)) contact.emails.push(email);
    if (!contact.phone && phone) contact.phone = phone;
    out.set(groupId, contact);
  }
  return out;
}

/** Active links by group. */
async function activeLinks(eventRef: Ref): Promise<Map<string, Doc>> {
  const snap = await eventRef.collection("registrationLinks").where("active", "==", true).get();
  return new Map(snap.docs.map((d) => [String(d.data().groupId), d]));
}

/** Groups that could have a link: people, and not signed up through the form. */
async function invitableGroups(eventRef: Ref): Promise<Doc[]> {
  const [groups, registrations, people] = await Promise.all([
    eventRef.collection("groups").get(),
    eventRef.collection("registrations").get(),
    eventRef.collection("participants").select("groupId", "status").get(),
  ]);
  const byForm = new Set(registrations.docs
    .filter((r) => r.data().kind !== "rsvp" && !["cancelled", "draft"].includes(r.data().status))
    .map((r) => r.id));
  const withPeople = new Set(people.docs
    .filter((p) => p.data().status !== "cancelled")
    .map((p) => String(p.data().groupId)));
  return groups.docs.filter((g) => withPeople.has(g.id) &&
    !(typeof g.data().registrationId === "string" && byForm.has(g.data().registrationId)));
}

/**
 * createRsvpLinks — "Create links for all invited groups" (Req 13b): a link
 * for every group with people that has none and did not sign up through
 * the form. Groups with a link keep it. Returns how many were made and kept.
 */
export const createRsvpLinks = onCall({timeoutSeconds: 540}, async (request) => {
  const data = (request.data ?? {}) as Record<string, unknown>;
  return withStructuredLogs({op: "createRsvpLinks", uid: request.auth?.uid ?? null, args: {eventId: data.eventId}}, async () => {
    const {eventRef, uid} = await managed(request.auth?.uid, data.eventId);
    const [groups, links] = await Promise.all([invitableGroups(eventRef), activeLinks(eventRef)]);
    let created = 0;
    for (const g of groups) {
      if (links.has(g.id)) continue;
      try {
        if (await ensureLink(eventRef, g.id, uid, "create") === "created") created++;
      } catch (e) {
        // A group that changed meanwhile (emptied, or registered) is skipped.
        if (!(e instanceof HttpsError) || e.code !== "failed-precondition") throw e;
      }
    }
    return {created, kept: links.size};
  });
});

/**
 * listRsvpLinks — every group with an active personal link (Req 13b, 64):
 * its name, delivery state (Not sent, Sent, Opened, Answered) with the
 * times, the link, and its contact's name, whether it has an email, and
 * the email and phone themselves only with `participants.readPrivate`.
 * `withoutLink` counts invitable groups with no link yet.
 */
export const listRsvpLinks = onCall({timeoutSeconds: 120}, async (request) => {
  const data = (request.data ?? {}) as Record<string, unknown>;
  return withStructuredLogs({op: "listRsvpLinks", uid: request.auth?.uid ?? null, args: {eventId: data.eventId}}, async () => {
    const {eventRef, held} = await managed(request.auth?.uid, data.eventId);
    const readsPrivate = held.includes("participants.readPrivate");
    const [links, groups] = await Promise.all([activeLinks(eventRef), invitableGroups(eventRef)]);
    const groupRefs = [...links.keys()].map((id) => eventRef.collection("groups").doc(id));
    const linkedGroups = groupRefs.length === 0 ? [] : await db().getAll(...groupRefs);
    const contacts = await contactsOf(eventRef, new Set(links.keys()));
    const value = await secret();
    const rows = linkedGroups.filter((g) => g.exists).map((g) => {
      const link = links.get(g.id)!.data();
      const contact = contacts.get(g.id);
      return {
        groupId: g.id,
        groupName: String(g.data()?.name ?? ""),
        state: deliveryState(link),
        link: rsvpLinkUrl(tokenWith(value, String(link.linkId))),
        sentAt: millis(link.sentAt),
        openedAt: millis(link.openedAt),
        answeredAt: millis(link.answeredAt),
        contactName: contact?.name ?? "",
        hasEmail: (contact?.emails.length ?? 0) > 0,
        email: readsPrivate ? (contact?.emails.join(", ") || null) : null,
        phone: readsPrivate ? contact?.phone ?? null : null,
      };
    }).sort((a, b) => a.groupName.localeCompare(b.groupName) || a.groupId.localeCompare(b.groupId));
    return {groups: rows, withoutLink: groups.filter((g) => !links.has(g.id)).length};
  });
});

/** Queues [template] to each of [contact]'s emails for [link], and stamps it sent. */
async function emailParty(args: {
  eventRef: Ref; event: Data; link: Doc; contact: Contact; template: "rsvpInvitation" | "rsvpReminder"; value: string;
}): Promise<void> {
  const {eventRef, event, link, contact, template, value} = args;
  const language = guestLanguage(event);
  const settings = registrationOf(event);
  const zone = typeof event.timeZone === "string" ? event.timeZone : "UTC";
  const deadline = settings.deadline === null ? null : new Intl.DateTimeFormat(language === "gu" ? "gu-IN" : "en-US", {
    timeZone: zone, weekday: "short", month: "short", day: "numeric", hour: "numeric", minute: "2-digit",
    timeZoneName: "short",
  }).format(new Date(settings.deadline));
  // "Please answer {{closes}}": by the deadline, or before the event.
  const closes = language === "gu" ?
    (deadline ? `${deadline} સુધીમાં` : "કાર્યક્રમ પહેલાં") :
    (deadline ? `by ${deadline}` : "before the event");
  for (const to of contact.emails) {
    await enqueueEmail(db(), {
      to, language, eventId: eventRef.id, template,
      data: {
        eventTitle: String(event.title ?? ""),
        date: eventDateText(event, language),
        closes,
        link: rsvpLinkUrl(tokenWith(value, String(link.data().linkId))),
      },
    });
  }
  const now = FieldValue.serverTimestamp();
  await link.ref.update({
    ...(link.data().sentAt ? {} : {sentAt: now}),
    ...(template === "rsvpInvitation" ? {invitedAt: now} : {remindedAt: now}),
    emailsSent: FieldValue.increment(contact.emails.length),
  });
}

/**
 * sendRsvpInvitations — the personal RSVP invitation email (Req 13b, 52):
 * the event's name, date and a button to the group's link, in the event's
 * first language. With `groupId`, to that group (again, if sent before;
 * `noLink`, `noEmail`); without, to every group with a link and an email
 * not yet sent one. Returns how many groups were sent it and how many
 * have no email.
 */
export const sendRsvpInvitations = onCall({timeoutSeconds: 540}, async (request) => {
  const data = (request.data ?? {}) as Record<string, unknown>;
  return withStructuredLogs({op: "sendRsvpInvitations", uid: request.auth?.uid ?? null, args: {eventId: data.eventId, groupId: data.groupId}}, async () => {
    const {eventRef, event} = await managed(request.auth?.uid, data.eventId);
    const links = await activeLinks(eventRef);
    const one = typeof data.groupId === "string" ? data.groupId : null;
    if (one !== null && !links.has(one)) {
      throw new HttpsError("failed-precondition", "This group has no link.", {reason: "noLink"});
    }
    const chosen = [...links.entries()].filter(([groupId, link]) =>
      one !== null ? groupId === one : link.data().sentAt == null);
    const contacts = await contactsOf(eventRef, new Set(chosen.map(([id]) => id)));
    if (one !== null && !(contacts.get(one)?.emails.length)) {
      throw new HttpsError("failed-precondition", "There's no email address to send to.", {reason: "noEmail"});
    }
    const value = await secret();
    let sent = 0;
    let noEmail = 0;
    for (const [groupId, link] of chosen) {
      const contact = contacts.get(groupId);
      if (!contact?.emails.length) {
        noEmail++;
        continue;
      }
      await emailParty({eventRef, event, link, contact, template: "rsvpInvitation", value});
      sent++;
    }
    return {sent, noEmail};
  });
});

/**
 * remindRsvp — "Remind those who haven't answered" (Req 50, WE-02): emails
 * every party whose link has no answer yet, with the deadline when there
 * is one. Answered parties get nothing. Returns how many groups were sent
 * it and how many unanswered groups have no email.
 */
export const remindRsvp = onCall({timeoutSeconds: 540}, async (request) => {
  const data = (request.data ?? {}) as Record<string, unknown>;
  return withStructuredLogs({op: "remindRsvp", uid: request.auth?.uid ?? null, args: {eventId: data.eventId}}, async () => {
    const {eventRef, event} = await managed(request.auth?.uid, data.eventId);
    const links = await activeLinks(eventRef);
    const unanswered = [...links.entries()].filter(([, link]) => link.data().answeredAt == null);
    const contacts = await contactsOf(eventRef, new Set(unanswered.map(([id]) => id)));
    const value = await secret();
    let sent = 0;
    let noEmail = 0;
    for (const [groupId, link] of unanswered) {
      const contact = contacts.get(groupId);
      if (!contact?.emails.length) {
        noEmail++;
        continue;
      }
      await emailParty({eventRef, event, link, contact, template: "rsvpReminder", value});
      sent++;
    }
    return {sent, noEmail};
  });
});
