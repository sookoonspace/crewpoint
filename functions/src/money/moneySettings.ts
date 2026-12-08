import {onCall, HttpsError} from "firebase-functions/v2/https";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {requireString, withStructuredLogs} from "../utils/logging";
import {assertNotArchived} from "../events/eventStatus";
import {requirePermission} from "../events/members";
import {stableJson} from "../registration/registrationSettings";
import {
  MoneySettings,
  MoneySettingsError,
  moneyCurrencySupported,
  parseMoneySettings,
} from "./settings";
import {moneyOf} from "./moneyOf";

export {moneyOf};

const db = getFirestore();

/**
 * Whether the event's Stripe account can take card payments. The account's
 * status arrives with #329 in `moneyAccount/current`; until then no event
 * has one, so none is Ready.
 */
export async function stripeReady(
  tx: FirebaseFirestore.Transaction,
  eventRef: FirebaseFirestore.DocumentReference
): Promise<boolean> {
  const account = await tx.get(eventRef.collection("moneyAccount").doc("current"));
  return account.exists && account.data()?.status === "ready";
}

/**
 * saveMoneySettings — `money.refund` sets the event's prices, ways to pay,
 * payment rules, donation box, refund policy and receipt details (Spec #321
 * Req 44, Technical Decision 1), checked by `parseMoneySettings` against
 * the event's categories and sessions and logged in `settingsLog`. Refused
 * for a currency money cannot use (`currencyUnsupported`), and turning on
 * "Payment needed to confirm" needs a Ready Stripe account
 * (`stripeNotReady`). Saving the same settings again records nothing.
 */
export const saveMoneySettings = onCall({timeoutSeconds: 30}, async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Must be signed in.");
  }
  const data = (request.data ?? {}) as {eventId?: unknown; money?: unknown};
  const eventId = requireString(data.eventId, "eventId");
  const uid = request.auth.uid;

  return withStructuredLogs(
    {op: "saveMoneySettings", uid, args: {eventId}},
    async () => {
      const eventRef = db.collection("events").doc(eventId);
      await db.runTransaction(async (tx) => {
        const eventDoc = await tx.get(eventRef);
        if (!eventDoc.exists) throw new HttpsError("not-found", "Event not found.");
        const eventData = eventDoc.data()!;
        assertNotArchived(eventData);
        await requirePermission(
          tx, eventRef, eventData, uid, "money.refund",
          "Only people who handle refunds can change fees and payments."
        );
        if (!moneyCurrencySupported(eventData.currency)) {
          throw new HttpsError(
            "failed-precondition",
            "Fees and payments aren't available in this event's currency.",
            {reason: "currencyUnsupported"}
          );
        }
        const [sessions, ready] = await Promise.all([
          tx.get(eventRef.collection("sessions")),
          stripeReady(tx, eventRef),
        ]);
        let settings: MoneySettings;
        try {
          settings = parseMoneySettings(data.money, {
            categoryIds: (eventData.settings?.categories ?? [])
              .map((c: {id?: unknown}) => c?.id)
              .filter((id: unknown): id is string => typeof id === "string"),
            sessionIds: sessions.docs.map((d) => d.id),
          });
        } catch (e) {
          if (e instanceof MoneySettingsError) {
            throw new HttpsError("invalid-argument", e.message, {reason: "invalid"});
          }
          throw e;
        }
        const before = moneyOf(eventData);
        if (settings.paymentToConfirm && !before.paymentToConfirm && !ready) {
          throw new HttpsError(
            "failed-precondition",
            "\"Payment needed to confirm\" needs the event's Stripe account to be ready.",
            {reason: "stripeNotReady"}
          );
        }
        if (stableJson(before) === stableJson(settings) && eventData.settings?.money !== undefined) return;
        tx.update(eventRef, {
          "settings.money": settings,
          "updatedAt": FieldValue.serverTimestamp(),
        });
        tx.set(eventRef.collection("settingsLog").doc(), {
          setting: "money",
          from: before,
          to: settings,
          changedBy: uid,
          changedAt: FieldValue.serverTimestamp(),
        });
      });
      return {success: true};
    }
  );
});
