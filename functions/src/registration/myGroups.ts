/**
 * The groups someone is a linked adult of (Spec #233 Req 44; #251), for
 * finding "their" registration: the groups whose `adultUids` hold them,
 * plus the `groupIds` on their member document. A linked adult of a
 * pending or waitlisted group is not a member yet (Req 60), so the
 * member document alone would miss them. At most 10, for an `in` query.
 */
import {ADDED} from "../money/groupFees";

type Ref = FirebaseFirestore.DocumentReference;
type Reader = {
  get(query: FirebaseFirestore.Query): Promise<FirebaseFirestore.QuerySnapshot>;
  get(ref: Ref): Promise<FirebaseFirestore.DocumentSnapshot>;
};

/** Reads through [tx] when given, else directly. */
export async function linkedGroupIds(
  tx: FirebaseFirestore.Transaction | null,
  eventRef: Ref,
  uid: string
): Promise<string[]> {
  const reader: Reader = tx ?? {
    get: ((target: FirebaseFirestore.Query | Ref) => target.get()) as Reader["get"],
  };
  const [member, groups] = await Promise.all([
    reader.get(eventRef.collection("members").doc(uid)),
    reader.get(eventRef.collection("groups").where("adultUids", "array-contains", uid).limit(10)),
  ]);
  const fromMember: string[] = Array.isArray(member.data()?.groupIds) ? member.data()!.groupIds : [];
  return [...new Set([...groups.docs.map((d) => d.id), ...fromMember])].slice(0, 10);
}

/**
 * The caller's sent registration in [eventRef] (never a draft), as its
 * contact or a linked adult; null when none.
 */
export async function findMyRegistration(
  tx: FirebaseFirestore.Transaction, eventRef: Ref, uid: string
): Promise<FirebaseFirestore.DocumentSnapshot | null> {
  const mine = await tx.get(eventRef.collection("registrations").where("contactUid", "==", uid).limit(1));
  const own = mine.docs.find((d) => d.data().status !== "draft");
  if (own) return own;
  const groupIds = await linkedGroupIds(tx, eventRef, uid);
  if (groupIds.length === 0) return null;
  const asAdult = await tx.get(eventRef.collection("registrations").where("groupId", "in", groupIds).limit(5));
  return asAdult.docs.find((d) => d.data().status !== ADDED) ?? null;
}
