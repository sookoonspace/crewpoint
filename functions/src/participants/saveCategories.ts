/**
 * saveCategories — the only way to change an event's age groups
 * (`settings.categories`; #351, owner decision Dec 9, 2026), with
 * `event.manage`. Rules refuse client changes.
 *
 * `preview: true` writes nothing and says who would move (by
 * [planCategoryMoves]). Otherwise the new age groups are saved, and with
 * `existing: "move"` each moved person gets their new `categoryId` and
 * `isChild` and their missing waivers are worked out again:
 *
 * - `fees: "keep"`: their stored fee line takes the new age group with
 *   its amount, in the same write as the person, so `onFeePeopleWritten`
 *   finds nothing to price again; Finance can still Apply new prices.
 * - `fees: "update"` (needs `money.refund`): the person changes alone,
 *   so the existing re-pricing prices them in their new age group at
 *   their own pricing date.
 *
 * Logged in `settingsLog` and, per moved group, in its registration's
 * `changes` (no amounts). Refusals: `invalid` (with `problems`),
 * `feesNeedRefund`.
 */
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {FieldValue, getFirestore, Timestamp} from "firebase-admin/firestore";
import {withStructuredLogs} from "../utils/logging";
import {readPermissions, requirePermission} from "../events/members";
import {CategoryDef} from "../imports/plan";
import {moneyDoc, storedFeeOf} from "../money/fees";
import {moneyOf} from "../money/moneyOf";
import {hasPrices} from "../money/settings";
import {acceptedOf, loadWaivers, missingFor} from "../registration/waiverAcceptance";
import {CategoryMove, planCategoryMoves} from "./categoryMoves";

const db = () => getFirestore();
type Data = FirebaseFirestore.DocumentData;
type Ref = FirebaseFirestore.DocumentReference;

const MAX_CATEGORIES = 20;
/** Writes per batch, under Firestore's 500. */
const BATCH = 400;

const invalid = (problems: string[]) =>
  new HttpsError("invalid-argument", "Some details need checking.", {reason: "invalid", problems});

/** The age groups as sent, checked, or the problems found. */
export function parseCategories(raw: unknown): CategoryDef[] {
  if (!Array.isArray(raw) || raw.length > MAX_CATEGORIES) throw invalid(["categories"]);
  const problems: string[] = [];
  const ids = new Set<string>();
  const out = raw.map((c: unknown, i: number): CategoryDef => {
    const at = `categories.${i}`;
    const d = (c ?? {}) as Data;
    const id = typeof d.id === "string" ? d.id.trim() : "";
    const name = typeof d.name === "string" ? d.name.trim() : "";
    if (!id || id.length > 60 || ids.has(id)) problems.push(`${at}.id`);
    ids.add(id);
    if (!name || name.length > 60) problems.push(`${at}.name`);
    const age = (v: unknown, key: string): number | undefined => {
      if (v === undefined || v === null) return undefined;
      if (!Number.isInteger(v) || (v as number) < 0 || (v as number) > 130) problems.push(`${at}.${key}`);
      return v as number;
    };
    const minAge = age(d.minAge, "minAge");
    const maxAge = age(d.maxAge, "maxAge");
    if (minAge !== undefined && maxAge !== undefined && minAge > maxAge) problems.push(`${at}.maxAge`);
    if (d.isChild !== undefined && typeof d.isChild !== "boolean") problems.push(`${at}.isChild`);
    return {
      id, name,
      ...(minAge !== undefined ? {minAge} : {}),
      ...(maxAge !== undefined ? {maxAge} : {}),
      ...(d.isChild === true ? {isChild: true} : {}),
    };
  });
  if (problems.length) throw invalid(problems);
  return out;
}

/** The event's first day, as registration counts ages. */
function firstDay(event: Data): string {
  const start = event.startDate instanceof Timestamp ? event.startDate.toDate() : new Date();
  return start.toISOString().slice(0, 10);
}

/** Every person with their birth date, read from private details. */
async function peopleOf(eventRef: Ref) {
  const people = await eventRef.collection("participants").get();
  const details = new Map<string, Data | undefined>();
  const refs = people.docs.map((d) => d.ref.collection("private").doc("details"));
  for (let i = 0; i < refs.length; i += 300) {
    const got = refs.length ? await db().getAll(...refs.slice(i, i + 300)) : [];
    for (const g of got) details.set(g.ref.parent.parent!.id, g.data());
  }
  return people.docs.map((d) => {
    const birth = details.get(d.id)?.birthDate;
    return {
      doc: d,
      person: {
        id: d.id,
        categoryId: typeof d.data().categoryId === "string" ? d.data().categoryId as string : null,
        birthDate: typeof birth === "string" && /^\d{4}-\d{2}-\d{2}$/.test(birth) ? birth : null,
      },
    };
  });
}

/** Moves counted by old and new age group, largest first. */
function summarise(moves: CategoryMove[]) {
  const counts = new Map<string, {from: string | null; to: string | null; count: number}>();
  for (const m of moves) {
    const key = `${m.from}>${m.to}`;
    const c = counts.get(key) ?? {from: m.from, to: m.to, count: 0};
    c.count++;
    counts.set(key, c);
  }
  return [...counts.values()].sort((a, b) => b.count - a.count);
}

export const saveCategories = onCall({timeoutSeconds: 300}, async (request) => {
  const uid = request.auth?.uid;
  const data = (request.data ?? {}) as Data;
  return withStructuredLogs({op: "saveCategories", uid: uid ?? null, args: {eventId: data.eventId}}, async () => {
    if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
    const eventId = typeof data.eventId === "string" ? data.eventId : "";
    if (!eventId) throw new HttpsError("invalid-argument", "eventId is required.");
    const categories = parseCategories(data.categories);
    const preview = data.preview === true;
    const existing = data.existing ?? "keep";
    const fees = data.fees ?? "keep";
    if (!["keep", "move"].includes(existing)) throw invalid(["existing"]);
    if (!["keep", "update"].includes(fees)) throw invalid(["fees"]);

    const eventRef = db().collection("events").doc(eventId);
    const eventDoc = await eventRef.get();
    if (!eventDoc.exists) throw new HttpsError("not-found", "We couldn't find this event.");
    const event = eventDoc.data()!;
    await requirePermission(null, eventRef, event, uid, "event.manage",
      "Only people who manage the event can change its age groups.");
    const held = await readPermissions(null, eventRef, event, uid);
    const priced = hasPrices(moneyOf(event));

    const before: CategoryDef[] = Array.isArray(event.settings?.categories) ? event.settings.categories : [];
    const people = await peopleOf(eventRef);
    const {moves, noBirthDate} = planCategoryMoves({
      people: people.map((p) => p.person), before, after: categories, on: firstDay(event),
    });
    if (preview) {
      return {
        total: moves.length, moves: summarise(moves), noBirthDate, priced,
        canUpdateFees: held.includes("money.refund"),
      };
    }
    const moving = existing === "move" ? moves : [];
    if (moving.length > 0 && priced && fees === "update" && !held.includes("money.refund")) {
      throw new HttpsError("permission-denied", "Only people who handle refunds can change fees.",
        {reason: "feesNeedRefund"});
    }

    const now = FieldValue.serverTimestamp();
    await eventRef.update({"settings.categories": categories, "updatedAt": now});
    await eventRef.collection("settingsLog").add({
      setting: "categories", action: "categoriesChanged", from: before, to: categories,
      existing, fees: moving.length > 0 && priced ? fees : null, moved: moving.length,
      changedBy: uid, changedAt: now,
    });
    if (moving.length === 0) return {moved: 0};

    const byId = new Map(people.map((p) => [p.person.id, p.doc]));
    const newById = new Map(categories.map((c) => [c.id, c]));
    const waivers = await loadWaivers(eventRef);
    const keepFees = !priced || fees === "keep";

    // One group at a time, so a group's people and its fee change together.
    const groups = new Map<string, CategoryMove[]>();
    for (const m of moving) {
      const g = String(byId.get(m.id)?.data().groupId ?? `_${m.id}`);
      groups.set(g, [...(groups.get(g) ?? []), m]);
    }
    let batch = db().batch();
    let writes = 0;
    const flush = async () => {
      if (writes > 0) await batch.commit();
      batch = db().batch();
      writes = 0;
    };
    for (const [groupId, groupMoves] of groups) {
      const registrations = groupId.startsWith("_") ? [] :
        (await eventRef.collection("registrations").where("groupId", "==", groupId).get()).docs;
      const moneyDocs = keepFees ?
        await Promise.all(registrations.map((r) => moneyDoc(r.ref).get())) : [];
      if (writes + groupMoves.length + registrations.length * 2 > BATCH) await flush();
      for (const m of groupMoves) {
        const doc = byId.get(m.id)!;
        const d = doc.data();
        const update: Data = {
          categoryId: m.to ?? FieldValue.delete(),
          isChild: m.to ? newById.get(m.to)?.isChild === true : d.isChild === true,
          updatedAt: now,
        };
        if (waivers.length > 0 && Array.isArray(d.missingWaivers)) {
          const missing = missingFor(
            {categoryId: m.to, signUps: Array.isArray(d.signUps) ? d.signUps : []}, waivers, acceptedOf(d));
          update.missingWaivers = missing;
          update.waiversMissing = missing.length > 0;
        }
        batch.update(doc.ref, update);
        writes++;
      }
      const moved = new Map(groupMoves.map((m) => [m.id, m.to]));
      for (const [i, reg] of registrations.entries()) {
        const money = moneyDocs[i];
        const fee = money ? storedFeeOf(money.data()) : null;
        if (fee && fee.lines.some((l) => moved.has(l.personId))) {
          batch.update(money!.ref, {
            "fee.lines": fee.lines.map((l) => moved.has(l.personId) ? {...l, categoryId: moved.get(l.personId)} : l),
          });
          writes++;
        }
        if (reg.data().status !== "added") {
          batch.set(reg.ref.collection("changes").doc(), {
            at: now, by: uid, action: "categoryChanged", people: groupMoves.length, fees: keepFees ? "keep" : "update",
          });
          writes++;
        }
      }
    }
    await flush();
    return {moved: moving.length};
  });
});
