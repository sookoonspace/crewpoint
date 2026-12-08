import {onCall, HttpsError} from "firebase-functions/v2/https";
import {withStructuredLogs} from "../utils/logging";
import {clock} from "../utils/clock";
import {registrationOf} from "../registration/registrationSettings";
import {eventBySlug} from "../registration/registrationForm";
import {loadFormInputs, readForm} from "../registration/submitRegistration";
import {linkedGroupIds} from "../registration/myGroups";
import {feeToStore, moneyDoc, StoredFee} from "./fees";
import {ADDED} from "./groupFees";
import {moneyOf} from "./moneyOf";
import {hasPrices} from "./settings";

const isRecord = (v: unknown): v is Record<string, unknown> =>
  typeof v === "object" && v !== null && !Array.isArray(v);

/**
 * quoteFee — the fee the server would store for the form as typed (Spec
 * #321 Req 13, #326), so Review shows the server's figure, which wins over
 * the form's own "Fee so far". Takes the same form as `submitRegistration`
 * and `updateRegistration` (with `completeRegistrationId` when completing),
 * prices it at today's rules, and keeps the caller's stored fee lines when
 * editing or completing. Writes nothing. Returns `{fee: null}` for an event
 * without prices; answers that do not check out are `invalid-argument`, as
 * they would be on Submit.
 */
export const quoteFee = onCall({timeoutSeconds: 30}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Must be signed in.");
  const data = isRecord(request.data) ? request.data : {};

  return withStructuredLogs({op: "quoteFee", uid, args: {slug: data.slug}}, async () => {
    const {slug, ref: eventRef} = await eventBySlug(data.slug);
    const eventDoc = await eventRef.get();
    if (!eventDoc.exists) throw new HttpsError("not-found", "We couldn't find this event.");
    const event = eventDoc.data()!;
    const settings = registrationOf(event);
    if (settings.slug !== slug) throw new HttpsError("not-found", "We couldn't find this event.");
    const money = moneyOf(event);
    if (!hasPrices(money)) return {fee: null};

    const {fields, sessions} = await loadFormInputs(eventRef);
    const form = readForm(data, {event, settings, fields, sessions});

    // The caller's registration (as contact or linked adult), or the
    // completion they are filling in, whose stored lines are kept.
    let registration: FirebaseFirestore.DocumentReference | null = null;
    if (typeof data.completeRegistrationId === "string" && data.completeRegistrationId) {
      registration = eventRef.collection("registrations").doc(data.completeRegistrationId);
    } else {
      const mine = await eventRef.collection("registrations").where("contactUid", "==", uid).limit(1).get();
      const own = mine.docs.find((d) => !["draft", "cancelled"].includes(d.data().status));
      if (own) {
        registration = own.ref;
      } else {
        const groupIds = await linkedGroupIds(null, eventRef, uid);
        if (groupIds.length > 0) {
          const asAdult = await eventRef.collection("registrations").where("groupId", "in", groupIds).limit(5).get();
          registration = asAdult.docs.find((d) => !["cancelled", ADDED].includes(d.data().status))?.ref ?? null;
        }
      }
    }
    const stored = registration ? (await moneyDoc(registration).get()).data() : undefined;
    // People already in the registration keep their IDs; new ones get a
    // stand-in, priced at today's rules either way.
    const fee: StoredFee | null = feeToStore({
      prices: money.prices, priced: true, money: stored, now: clock.now(),
      people: form.people.map((p, i) => ({id: p.id ?? `new-${i}`, categoryId: p.categoryId, addOns: p.signUps})),
    });
    return {fee};
  });
});
