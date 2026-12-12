import {onCall, HttpsError} from "firebase-functions/v2/https";
import {getFirestore} from "firebase-admin/firestore";
import {deleteEventCompletely} from "./eventDeletion";
import {requireString, withStructuredLogs} from "../utils/logging";

import {requirePermission} from "./members";
const db = getFirestore();

/**
 * deleteEvent — deletes an event and all subcollections.
 *
 * - Caller must be the event creator (owner)
 * - Streams delete of `messages`, `expenses`, `tasks` subcollections
 *   in pages of 500 (bounded memory; safe for 100k+ message events)
 * - Deletes any active invite codes for the event
 * - Deletes the event doc itself
 *
 * **Memory bound**: at most 500 doc refs in flight at any time. The
 * 256 MiB function memory cap is never approached regardless of
 * subcollection size.
 *
 * Idempotency: a retry that runs after the first attempt deleted some
 * subset of docs simply re-pages through the surviving docs (Firestore
 * tolerates `delete` on a missing doc; the streaming pattern handles
 * gaps without special-casing). The second invocation either finds
 * `not-found` on the event doc (already deleted) or finds an empty
 * subcollection page on the first iteration of each loop.
 */
export const deleteEvent = onCall(
  {timeoutSeconds: 540, memory: "256MiB"},
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Must be signed in.");
    }

    const data = (request.data ?? {}) as {eventId?: unknown};
    const eventId = requireString(data.eventId, "eventId");

    const uid = request.auth.uid;

    return withStructuredLogs(
      {op: "deleteEvent", uid, args: {eventId}},
      async () => {
        const eventRef = db.collection("events").doc(eventId);
        const eventDoc = await eventRef.get();
        if (!eventDoc.exists) {
          throw new HttpsError("not-found", "Event not found.");
        }

        const eventData = eventDoc.data()!;
        // Only the Owner holds `event.transfer`, and deleting is theirs too.
        await requirePermission(
          null,
          eventRef,
          eventData,
          uid,
          "event.transfer",
          "Only the event owner can delete the event."
        );

        // The money record is kept (Spec #321 Req 35; #333): an event
        // that took payments is cancelled, never deleted.
        const tally = (await eventRef.collection("moneyTally").doc("current").get()).data();
        const moved = (k: string) => typeof tally?.[k] === "number" && tally[k] !== 0;
        if (tally && ((typeof tally.nextReceipt === "number" && tally.nextReceipt > 1) ||
          ["paid", "refunded", "pending", "donationsReceived"].some(moved))) {
          throw new HttpsError("failed-precondition",
            "This event has payments, so it can't be deleted. Cancel it instead.", {reason: "moneyExists"});
        }

        await deleteEventCompletely(eventRef, eventData);

        return {success: true};
      }
    );
  }
);
