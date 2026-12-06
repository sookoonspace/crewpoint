import {onCall, HttpsError} from "firebase-functions/v2/https";
import {createHash, createHmac, randomBytes} from "crypto";
import {fieldGujarati} from "./fieldText";
import {FieldValue, getFirestore, Timestamp} from "firebase-admin/firestore";
import {withStructuredLogs, requireString} from "../utils/logging";
import {allowRequest, callerAddress} from "../utils/rateLimit";
import {requirePermission} from "../events/members";
import {hostingDomain} from "../account/signInLink";
import {FieldDef, filterTagsFor} from "../imports/plan";
import {mapLegacyStatus} from "../events/eventStatus";
import {registrationOf} from "./registrationSettings";
import {publicEventView} from "./publicEvent";
import {isShown} from "./conditions";
import {isEmpty, loadFormInputs, validAnswer} from "./submitRegistration";
import {offerOnwardNow} from "./offers";
import {planRsvp, RsvpGuest} from "./rsvp";

/**
 * Personal RSVP links (Spec #233 Req 13, 13a, 47-49, 62; TD 1; #252).
 *
 * Each invited group has at most one active link,
 * `events/{id}/registrationLinks/{tokenHash}` (no client access). The token
 * itself is never stored: it is an HMAC of the link's own random ID under
 * `serverSecrets/rsvpLinks`, 128 bits, so the server can show the link to
 * the committee again while the database holds only its hash. A guest
 * opens `/r/:token` with no account; `getRsvp` and `saveRsvp` accept
 * visitors who aren't signed in, require App Check, and allow about 60
 * opens a minute per address and 30 saves an hour per link. A missing,
 * wrong or turned-off token is `not-found` with `reason: "invalid"`, which
 * says nothing about the event.
 *
 * Saving answers keeps one registration per group (`kind: "rsvp"`,
 * `contactUid: null`, `submitted`, `size` the places it takes) with `rsvp`
 * answers by person, mirrors each answer onto the person (`rsvp`, locked by
 * rules) and moves the event's places by the change in Yes. Links make no
 * one a member (Req 62); a guest who later signs in is linked by Stage 1's
 * account linking.
 */

const db = () => getFirestore();
type Data = FirebaseFirestore.DocumentData;
type Ref = FirebaseFirestore.DocumentReference;

/** About 60 opens a minute per address, as the event page (Req 13a). */
export const RSVP_OPENS_PER_MINUTE = 60;
/** About 30 saves an hour per link (Req 13a). */
export const RSVP_SAVES_PER_HOUR = 30;
const MINUTE = 60 * 1000;
const HOUR = 60 * MINUTE;
const enforceAppCheck = process.env.FUNCTIONS_EMULATOR !== "true";
const TOKEN = /^[A-Za-z0-9_-]{22}$/;

/** A link's token from its ID under [secret]: 128 bits, URL-safe. Pure. */
export function tokenWith(secret: string, linkId: string): string {
  return createHmac("sha256", secret).update(`rsvp:${linkId}`).digest().subarray(0, 16).toString("base64url");
}

/** What the database keeps of a token. */
export function hashToken(token: string): string {
  return createHash("sha256").update(token).digest("hex");
}

let cached: string | null = null;

export async function secret(): Promise<string> {
  if (cached) return cached;
  const ref = db().collection("serverSecrets").doc("rsvpLinks");
  cached = await db().runTransaction(async (tx) => {
    const existing = await tx.get(ref);
    if (existing.exists) return existing.data()!.value as string;
    const value = randomBytes(32).toString("hex");
    tx.set(ref, {value});
    return value;
  });
  return cached;
}

/** The link a guest opens. */
export function rsvpLinkUrl(token: string): string {
  return `https://${hostingDomain()}/r/${token}`;
}

function invalid(): HttpsError {
  return new HttpsError("not-found", "This invitation is no longer valid.", {reason: "invalid"});
}

function rateLimited(): HttpsError {
  return new HttpsError("resource-exhausted", "Please try again in a few minutes.", {reason: "rateLimited"});
}

/** The active link a token opens, or `invalid`. */
async function linkFor(rawToken: unknown): Promise<{hash: string; ref: Ref; eventRef: Ref; link: Data}> {
  const token = typeof rawToken === "string" ? rawToken : "";
  if (!TOKEN.test(token)) throw invalid();
  const hash = hashToken(token);
  const found = await db().collectionGroup("registrationLinks").where("tokenHash", "==", hash).limit(1).get();
  const doc = found.docs[0];
  if (!doc || doc.data().active !== true) throw invalid();
  return {hash, ref: doc.ref, eventRef: doc.ref.parent.parent!, link: doc.data()};
}

/** Whether answers may change now (Req 14, 47): published or live, before the deadline. */
function stateOf(event: Data, deadline: number | null, now: number): "open" | "closed" | "notOpen" {
  const end = event.endDate instanceof Timestamp ? event.endDate.toDate() : null;
  const status = mapLegacyStatus(event.status, end, new Date(now));
  if (status === "draft") return "notOpen";
  if (!["published", "live"].includes(status)) return "closed";
  return deadline !== null && now > deadline ? "closed" : "open";
}

/** The party's people: invited guests first, then extras, oldest first. */
export async function partyOf(eventRef: Ref, groupId: string, tx?: FirebaseFirestore.Transaction) {
  const query = eventRef.collection("participants").where("groupId", "==", groupId);
  const snap = tx ? await tx.get(query) : await query.get();
  const millis = (v: unknown) => (v instanceof Timestamp ? v.toMillis() : 0);
  return snap.docs
    .filter((d) => d.data().status !== "cancelled")
    .sort((a, b) => Number(typeof a.data().guestOf === "string") - Number(typeof b.data().guestOf === "string") ||
      millis(a.data().createdAt) - millis(b.data().createdAt) || a.id.localeCompare(b.id));
}

const guestOfDoc = (d: FirebaseFirestore.QueryDocumentSnapshot): RsvpGuest => ({
  id: d.id,
  name: String(d.data().name ?? ""),
  guestOf: typeof d.data().guestOf === "string" ? d.data().guestOf : null,
  rsvp: d.data().rsvp,
});

/** The questions the form asks (Req 16), as the registration form lists them. */
function askedFields(fields: FieldDef[], settings: ReturnType<typeof registrationOf>, order: Map<string, number>) {
  const asked = new Set(settings.sections.flatMap((s) => s.fieldIds));
  return fields
    .filter((f) => asked.has(f.id))
    .sort((a, b) => ((order.get(a.id) ?? 0) - (order.get(b.id) ?? 0)) || a.id.localeCompare(b.id));
}

/** How many extra guests the party may bring: the link's own number, else the event's. */
const allowanceOf = (link: Data, settings: ReturnType<typeof registrationOf>) =>
  typeof link.extraGuests === "number" ? link.extraGuests : settings.extraGuests;

/**
 * getRsvp — what a personal link shows (Req 47): the event's public view
 * (never its ID), the party's name, each guest with their answer and
 * their answers to the form's questions, how many extra guests they may
 * bring, and the questions with their conditions. A draft event is only
 * `{state: "notOpen"}`; past the deadline or once ended it is `closed`,
 * showing the answers without changing them. Marks the link opened.
 */
export const getRsvp = onCall({timeoutSeconds: 20, enforceAppCheck}, async (request) => {
  const data = (request.data ?? {}) as {token?: unknown};
  const subject = callerAddress(request.rawRequest as never);
  return withStructuredLogs({op: "getRsvp", uid: request.auth?.uid ?? "anonymous", args: {}}, async () => {
    if (!await allowRequest(db(), {bucket: "rsvpPage", subject, limit: RSVP_OPENS_PER_MINUTE, windowMs: MINUTE})) {
      throw rateLimited();
    }
    const {ref, eventRef, link} = await linkFor(data.token);
    const eventDoc = await eventRef.get();
    if (!eventDoc.exists) throw invalid();
    const event = eventDoc.data()!;
    const settings = registrationOf(event);
    const now = Date.now();
    const state = stateOf(event, settings.deadline, now);
    if (state === "notOpen") return {state};

    const groupRef = eventRef.collection("groups").doc(String(link.groupId));
    const [group, groupPrivate, people, fieldSnap, inputs] = await Promise.all([
      groupRef.get(),
      groupRef.collection("private").doc("details").get(),
      partyOf(eventRef, groupRef.id),
      eventRef.collection("fields").get(),
      loadFormInputs(eventRef),
    ]);
    if (!group.exists) throw invalid();
    const privates = await Promise.all(people.map((d) => d.ref.collection("private").doc("details").get()));
    const order = new Map(fieldSnap.docs.map((d) => [d.id, Number(d.data().order ?? 0)]));
    if (!link.openedAt) await ref.update({openedAt: FieldValue.serverTimestamp()});

    const view = publicEventView({event, registration: settings, placesUsed: 0, now});
    if (view.state === "notOpen") return {state: "notOpen"};
    const {placesRemain: _p, mode: _m, ...shown} = view;
    return {
      ...shown,
      state,
      groupName: String(group.data()?.name ?? ""),
      guests: people.map((d, i) => {
        const p = d.data();
        return {
          id: d.id,
          name: String(p.name ?? ""),
          isChild: p.isChild === true,
          categoryId: typeof p.categoryId === "string" ? p.categoryId : null,
          guestOf: typeof p.guestOf === "string" ? p.guestOf : null,
          answer: ["yes", "no", "maybe"].includes(p.rsvp) ? p.rsvp : null,
          answers: {...(p.fields ?? {}), ...(privates[i].data()?.fields ?? {})},
        };
      }),
      groupAnswers: {...(group.data()?.fields ?? {}), ...(groupPrivate.data()?.fields ?? {})},
      extraGuests: allowanceOf(link, settings),
      fields: askedFields(inputs.fields, settings, order).map((f) => ({
        id: f.id, label: f.label, type: f.type, options: f.options, required: f.required,
        scope: f.scope === "group" ? "group" : "participant",
        visibility: f.visibility === "private" ? "private" : "standard",
        gu: fieldGujarati(f.gu),
      })),
      conditions: settings.conditions,
      categories: Array.isArray(event.settings?.categories) ? event.settings.categories : [],
      answered: link.answeredAt != null,
    };
  });
});

const isRecord = (v: unknown): v is Record<string, unknown> =>
  typeof v === "object" && v !== null && !Array.isArray(v);

/** One person's answers to the asked questions, checked; Yes makes required ones required. */
function readAnswers(raw: unknown, {fields, settings, categoryId, required, at, problems}: {
  fields: FieldDef[];
  settings: ReturnType<typeof registrationOf>;
  categoryId: string | null;
  required: boolean;
  at: string;
  problems: string[];
}): {standard: Record<string, unknown>; private: Record<string, unknown>; cleared: string[]} {
  const answers = isRecord(raw) ? raw : {};
  const out = {standard: {} as Record<string, unknown>, private: {} as Record<string, unknown>, cleared: [] as string[]};
  for (const field of fields) {
    const value = answers[field.id];
    if (!isShown(settings.conditions[field.id], {categoryId, answers}) || isEmpty(value)) {
      if (required && field.required && isShown(settings.conditions[field.id], {categoryId, answers})) {
        problems.push(`${at}.${field.id}`);
      }
      out.cleared.push(field.id);
      continue;
    }
    if (!validAnswer(field, value)) {
      problems.push(`${at}.${field.id}`);
      continue;
    }
    (field.visibility === "private" ? out.private : out.standard)[field.id] = value;
  }
  return out;
}

/** Answers merged into a record's `fields`, asked ones replaced. */
function merged(existing: unknown, asked: string[], given: Record<string, unknown>): Record<string, unknown> {
  const out: Record<string, unknown> = {...(isRecord(existing) ? existing : {})};
  for (const id of asked) delete out[id];
  return {...out, ...given};
}

/**
 * saveRsvp — a guest saves the party's answers from its personal link
 * (Req 47-49): `answers` by invited guest (`yes`, `no` or `maybe`; anyone
 * left out keeps theirs), `people` their answers to the form's questions
 * (required ones only for Yes), `extras` the extra guests (`id` for one
 * saved before, `name`, `guestOf` an invited guest saying Yes, `answers`),
 * and `groupAnswers`. Refusals: `invalid`, `rateLimited`, `failed-precondition`
 * `notOpen` or `closed`, `invalid-argument` `invalid` with `problems`.
 */
export const saveRsvp = onCall({timeoutSeconds: 30, enforceAppCheck}, async (request) => {
  const data = isRecord(request.data) ? request.data : {};
  return withStructuredLogs({op: "saveRsvp", uid: request.auth?.uid ?? "anonymous", args: {}}, async () => {
    const found = await linkFor(data.token);
    if (!await allowRequest(db(), {
      bucket: "rsvpSave", subject: found.hash, limit: RSVP_SAVES_PER_HOUR, windowMs: HOUR,
    })) throw rateLimited();
    const {eventRef} = found;
    const {fields: allFields} = await loadFormInputs(eventRef);

    const outcome = await db().runTransaction(async (tx) => {
      const [linkDoc, eventDoc] = await Promise.all([tx.get(found.ref), tx.get(eventRef)]);
      const link = linkDoc.data();
      if (!link || link.active !== true || !eventDoc.exists) throw invalid();
      const event = eventDoc.data()!;
      const settings = registrationOf(event);
      const state = stateOf(event, settings.deadline, Date.now());
      if (state === "notOpen") throw new HttpsError("failed-precondition", "Not open yet.", {reason: "notOpen"});
      if (state === "closed") throw new HttpsError("failed-precondition", "Answers can no longer be changed.", {reason: "closed"});

      const groupId = String(link.groupId);
      const groupRef = eventRef.collection("groups").doc(groupId);
      const tallyRef = eventRef.collection("registrationTally").doc("current");
      const registrationRef = typeof link.registrationId === "string" ?
        eventRef.collection("registrations").doc(link.registrationId) :
        eventRef.collection("registrations").doc();
      const [group, people, tally, registration] = await Promise.all([
        tx.get(groupRef), partyOf(eventRef, groupId, tx), tx.get(tallyRef), tx.get(registrationRef),
      ]);
      if (!group.exists) throw invalid();
      const privateRefs = people.map((d) => d.ref.collection("private").doc("details"));
      const privates = await Promise.all(privateRefs.map((r) => tx.get(r)));
      const groupPrivateRef = groupRef.collection("private").doc("details");
      const groupPrivate = await tx.get(groupPrivateRef);

      const guests = people.map(guestOfDoc);
      const plan = planRsvp({
        guests, answers: data.answers, extras: data.extras, allowance: allowanceOf(link, settings),
      });
      const problems = [...plan.problems];
      const asked = askedFields(allFields, settings, new Map());
      const personFields = asked.filter((f) => f.scope === "participant");
      const groupFields = asked.filter((f) => f.scope === "group");
      const peopleAnswers = isRecord(data.people) ? data.people : {};
      const rawExtras = Array.isArray(data.extras) ? data.extras : [];

      // Invited guests: answer, then their questions while coming or maybe.
      const answerOf = (g: RsvpGuest): string =>
        plan.answers[g.id] ?? (typeof g.rsvp === "string" ? g.rsvp : "notAnswered");
      const now = FieldValue.serverTimestamp();
      const answersById: Record<string, string> = {};
      const writes: Array<() => void> = [];
      people.forEach((doc, i) => {
        const g = guests[i];
        if (g.guestOf !== null) return;
        const answer = answerOf(g);
        answersById[g.id] = answer;
        const p = doc.data();
        const update: Record<string, unknown> = {
          rsvp: answer, registrationId: registrationRef.id, registrationStatus: "submitted", updatedAt: now,
        };
        if ((answer === "yes" || answer === "maybe") && g.id in peopleAnswers) {
          const read = readAnswers(peopleAnswers[g.id], {
            fields: personFields, settings, categoryId: p.categoryId ?? null,
            required: answer === "yes", at: `people.${g.id}`, problems,
          });
          const standard = merged(p.fields, personFields.map((f) => f.id), read.standard);
          update.fields = standard;
          update.filterTags = filterTagsFor(allFields, standard);
          const privateFields = merged(privates[i].data()?.fields, personFields.map((f) => f.id), read.private);
          writes.push(() => tx.set(privateRefs[i], {fields: privateFields, updatedAt: now}, {merge: true}));
        } else if (answer === "yes") {
          // Yes with nothing sent still needs the required questions.
          readAnswers({...(p.fields ?? {}), ...(privates[i].data()?.fields ?? {})}, {
            fields: personFields, settings, categoryId: p.categoryId ?? null,
            required: true, at: `people.${g.id}`, problems,
          });
        }
        writes.push(() => tx.update(doc.ref, update));
      });

      // Extra guests: kept, renamed, added or removed (Req 49).
      const byId = new Map(people.map((d, i) => [d.id, i]));
      plan.extras.forEach((extra, i) => {
        const index = extra.id === null ? undefined : byId.get(extra.id);
        const existing = index === undefined ? undefined : people[index].data();
        const read = readAnswers(isRecord(rawExtras[i]) ? rawExtras[i].answers : {}, {
          fields: personFields, settings, categoryId: existing?.categoryId ?? null,
          required: true, at: `extras.${i}`, problems,
        });
        const standard = merged(existing?.fields, personFields.map((f) => f.id), read.standard);
        const record = {
          name: extra.name, sortName: extra.name.toLowerCase(), guestOf: extra.guestOf,
          fields: standard, filterTags: filterTagsFor(allFields, standard), rsvp: "yes",
          registrationId: registrationRef.id, registrationStatus: "submitted", updatedAt: now,
        };
        const ref = index === undefined ? eventRef.collection("participants").doc() : people[index].ref;
        answersById[ref.id] = "yes";
        writes.push(() => {
          if (index === undefined) {
            tx.set(ref, {
              ...record, groupId, isChild: false, status: "active", categoryId: null,
              createdBy: "personalLink", createdAt: now,
            });
          } else {
            tx.update(ref, record);
          }
          const privateFields = merged(index === undefined ? {} : privates[index].data()?.fields,
            personFields.map((f) => f.id), read.private);
          tx.set(ref.collection("private").doc("details"), {fields: privateFields, updatedAt: now}, {merge: true});
        });
      });
      for (const id of plan.removed) {
        const index = byId.get(id)!;
        writes.push(() => {
          tx.delete(privateRefs[index]);
          tx.delete(people[index].ref);
        });
      }

      // The party's own questions, asked once.
      if (isRecord(data.groupAnswers) && groupFields.length > 0) {
        const read = readAnswers(data.groupAnswers, {
          fields: groupFields, settings, categoryId: null, required: plan.yes > 0, at: "group", problems,
        });
        const standard = merged(group.data()?.fields, groupFields.map((f) => f.id), read.standard);
        const privateFields = merged(groupPrivate.data()?.fields, groupFields.map((f) => f.id), read.private);
        writes.push(() => {
          tx.update(groupRef, {fields: standard, filterTags: filterTagsFor(allFields, standard, "group")});
          tx.set(groupPrivateRef, {fields: privateFields, updatedAt: now}, {merge: true});
        });
      }
      if (problems.length > 0) {
        throw new HttpsError("invalid-argument", "Some answers need checking.", {reason: "invalid", problems});
      }

      // Places move by the change in Yes (Req 48); invited guests are never waitlisted.
      const before = registration.exists ? Number(registration.data()?.size ?? 0) : 0;
      const placesUsed = Number(tally.data()?.placesUsed ?? 0) + plan.yes - before;
      for (const write of writes) write();
      tx.set(groupRef, {registrationId: registrationRef.id, registrationStatus: "submitted", updatedAt: now}, {merge: true});
      tx.set(tallyRef, {placesUsed: Math.max(0, placesUsed), updatedAt: now}, {merge: true});
      if (registration.exists) {
        tx.update(registrationRef, {size: plan.yes, rsvp: answersById, updatedAt: now});
      } else {
        tx.set(registrationRef, {
          groupId, contactUid: null, kind: "rsvp", status: "submitted", size: plan.yes, rsvp: answersById,
          submittedAt: now, updatedAt: now, waitlistPosition: null, cancelReason: null, mergedInto: null,
          duplicateOf: null, extraGuestsAllowed: allowanceOf(link, settings),
        });
      }
      const previous = registration.data()?.rsvp ?? {};
      tx.set(registrationRef.collection("changes").doc(), {
        at: now, by: null, via: "personalLink", action: registration.exists ? "rsvpChanged" : "rsvpAnswered",
        fields: Object.keys(answersById)
          .filter((id) => previous[id] !== answersById[id])
          .map((id) => ({field: `rsvp.${id}`, from: previous[id] ?? null, to: answersById[id]})),
      });
      tx.update(found.ref, {answeredAt: now, registrationId: registrationRef.id});
      const counts = Object.values(answersById);
      return {
        freed: plan.yes < before,
        result: {
          yes: plan.yes,
          maybe: counts.filter((a) => a === "maybe").length,
          no: counts.filter((a) => a === "no").length,
        },
      };
    });
    // Places a party gave up go to the waitlist, if any (Req 34).
    if (outcome.freed) await offerOnwardNow(db(), eventRef.id);
    return outcome.result;
  });
});

/** The committee's view of a group's link. */
async function linkState(eventRef: Ref, groupId: string, settings: ReturnType<typeof registrationOf>) {
  const snap = await eventRef.collection("registrationLinks")
    .where("groupId", "==", groupId).where("active", "==", true).limit(1).get();
  const link = snap.docs[0]?.data();
  const millis = (v: unknown) => (v instanceof Timestamp ? v.toMillis() : null);
  return {
    active: link !== undefined,
    link: link ? rsvpLinkUrl(tokenWith(await secret(), String(link.linkId))) : null,
    createdAt: millis(link?.createdAt),
    sentAt: millis(link?.sentAt),
    openedAt: millis(link?.openedAt),
    answeredAt: millis(link?.answeredAt),
    extraGuests: typeof link?.extraGuests === "number" ? link.extraGuests : null,
    defaultExtraGuests: settings.extraGuests,
  };
}

async function managed(uid: string | undefined, data: Record<string, unknown>) {
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const eventId = requireString(data.eventId, "eventId");
  const groupId = requireString(data.groupId, "groupId");
  const eventRef = db().collection("events").doc(eventId);
  const eventDoc = await eventRef.get();
  if (!eventDoc.exists) throw new HttpsError("not-found", "We couldn't find this event.");
  const event = eventDoc.data()!;
  await requirePermission(null, eventRef, event, uid, "registrations.manage",
    "You don't have permission to manage registrations.");
  return {eventRef, event, groupId, settings: registrationOf(event)};
}

/**
 * getRsvpLink — a group's personal link for `registrations.manage`: whether
 * it has an active one, the link itself, when it was made, opened and
 * answered, and its extra guests (null means the event's number).
 */
export const getRsvpLink = onCall({timeoutSeconds: 20}, async (request) => {
  const uid = request.auth?.uid;
  const data = isRecord(request.data) ? request.data : {};
  return withStructuredLogs({op: "getRsvpLink", uid: uid ?? null, args: {eventId: data.eventId, groupId: data.groupId}}, async () => {
    const {eventRef, groupId, settings} = await managed(uid, data);
    return linkState(eventRef, groupId, settings);
  });
});

/**
 * Makes [groupId]'s personal link (Req 13, 13b): `create` keeps an active
 * one, `replace` stops the old token at once. Marks the group's invited
 * people `notAnswered` until they answer. Returns whether a link was made.
 * Refusals: `not-found`, `noPeople`, `registered` (the group signed up
 * through the form).
 */
export async function ensureLink(eventRef: Ref, groupId: string, uid: string,
  action: "create" | "replace"): Promise<"created" | "kept"> {
  const value = await secret();
  return db().runTransaction(async (tx) => {
    const groupRef = eventRef.collection("groups").doc(groupId);
    const [group, active, people] = await Promise.all([
      tx.get(groupRef),
      tx.get(eventRef.collection("registrationLinks").where("groupId", "==", groupId).where("active", "==", true).limit(1)),
      partyOf(eventRef, groupId, tx),
    ]);
    if (!group.exists) throw new HttpsError("not-found", "We couldn't find this group.");
    const current = active.docs[0];
    const now = FieldValue.serverTimestamp();
    if (action === "create" && current) return "kept";
    if (people.length === 0) {
      throw new HttpsError("failed-precondition", "Add people to the group first.", {reason: "noPeople"});
    }
    const registrationId = group.data()?.registrationId;
    if (typeof registrationId === "string" && !current) {
      const registration = await tx.get(eventRef.collection("registrations").doc(registrationId));
      if (registration.exists && registration.data()?.kind !== "rsvp" &&
        registration.data()?.status !== "cancelled") {
        throw new HttpsError("failed-precondition", "This group registered through the form.", {reason: "registered"});
      }
    }
    const linkId = randomBytes(16).toString("hex");
    const tokenHash = hashToken(tokenWith(value, linkId));
    if (current) tx.update(current.ref, {active: false, turnedOffAt: now, turnedOffBy: uid, replacedBy: tokenHash});
    tx.set(eventRef.collection("registrationLinks").doc(tokenHash), {
      groupId, linkId, tokenHash, active: true, createdAt: now, createdBy: uid,
      extraGuests: current?.data().extraGuests ?? null,
      ...(current?.data().registrationId ? {registrationId: current.data().registrationId} : {}),
    });
    for (const p of people) {
      if (p.data().rsvp === undefined && p.data().guestOf === undefined) {
        tx.update(p.ref, {rsvp: "notAnswered", updatedAt: now});
      }
    }
    return "created";
  });
}

type LinkAction = "create" | "replace" | "turnOff" | "setExtraGuests";

/**
 * manageRsvpLink — `registrations.manage` makes, replaces or turns off a
 * group's personal link, or sets how many extra guests it may bring
 * (Req 13, 49): `create` (a group with a link keeps it), `replace` (the old
 * token stops working at once), `turnOff`, `setExtraGuests` with
 * `extraGuests` 0 to 20, or null for the event's number. Making a link
 * marks the group's people `notAnswered` until they answer. Refusals:
 * `noPeople`, `registered` (the group signed up through the form), `noLink`.
 */
export const manageRsvpLink = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  const data = isRecord(request.data) ? request.data : {};
  const action = data.action as LinkAction;
  return withStructuredLogs({op: "manageRsvpLink", uid: uid ?? null, args: {eventId: data.eventId, groupId: data.groupId, action}}, async () => {
    if (!["create", "replace", "turnOff", "setExtraGuests"].includes(action)) {
      throw new HttpsError("invalid-argument", "Unknown action.");
    }
    const {eventRef, groupId, settings} = await managed(uid, data);
    const extraGuests = data.extraGuests === null ? null : data.extraGuests;
    if (action === "setExtraGuests" && extraGuests !== null &&
      !(Number.isInteger(extraGuests) && (extraGuests as number) >= 0 && (extraGuests as number) <= 20)) {
      throw new HttpsError("invalid-argument", "Extra guests must be 0 to 20.");
    }
    if (action === "create" || action === "replace") {
      await ensureLink(eventRef, groupId, uid!, action);
    } else {
      await db().runTransaction(async (tx) => {
        const active = await tx.get(eventRef.collection("registrationLinks")
          .where("groupId", "==", groupId).where("active", "==", true).limit(1));
        const current = active.docs[0];
        if (!current) throw new HttpsError("failed-precondition", "This group has no link.", {reason: "noLink"});
        tx.update(current.ref, action === "turnOff" ?
          {active: false, turnedOffAt: FieldValue.serverTimestamp(), turnedOffBy: uid} : {extraGuests});
      });
    }
    return linkState(eventRef, groupId, settings);
  });
});
