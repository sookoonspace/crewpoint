/** Finding a registration's contact for email. */
import {getAuth} from "firebase-admin/auth";
import {normaliseEmail} from "../mail/outbox";

type Ref = FirebaseFirestore.DocumentReference;
type Data = FirebaseFirestore.DocumentData;

/** The contact's address for [registrationId], from their private details or account. */
export async function contactEmail(eventRef: Ref, reg: Data, registrationId: string): Promise<string | null> {
  if (!reg.contactUid) return null;
  const contact = await eventRef.collection("participants")
    .where("registrationId", "==", registrationId).where("uid", "==", reg.contactUid).limit(1).get();
  const details = contact.docs[0] ?
    (await contact.docs[0].ref.collection("private").doc("details").get()).data() : undefined;
  const fromDraft = reg.draft?.email;
  let email = normaliseEmail(details?.email) ?? normaliseEmail(fromDraft);
  if (!email) {
    try {
      email = normaliseEmail((await getAuth().getUser(reg.contactUid)).email);
    } catch {
      email = null;
    }
  }
  return email;
}

