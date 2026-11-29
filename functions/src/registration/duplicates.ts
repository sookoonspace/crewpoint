import {createHash} from "crypto";

/**
 * The duplicate matcher (Spec #233 Req 38; #250), pure. A likely duplicate
 * is someone whose normalised name and birth date match, or whose
 * normalised name matches and whose group's contact email or phone
 * matches. Each person gives match keys, hashes of those pairs, so the
 * server can store and look them up without keeping birth dates or
 * contact details beside them. Cases in `test/fixtures/duplicate_cases.json`.
 */

/** Lower case, accents dropped, runs of spaces as one, trimmed. */
export function normaliseName(name: string): string {
  return name
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "")
    .toLowerCase()
    .replace(/\s+/g, " ")
    .trim();
}

export type KeyKind = "birthDate" | "email" | "phone";

export interface DuplicateKey {
  kind: KeyKind;
  /** A hash of the normalised name and the other value; safe to store. */
  key: string;
}

const hash = (parts: string[]) => createHash("sha256").update(parts.join("\u0000")).digest("hex");

/**
 * [person]'s match keys, with their group's [contact]: none without a
 * name, and one for each of the birth date, contact email and phone known.
 */
export function duplicateKeys(
  person: {name: string; birthDate?: string | null},
  contact: {email?: string | null; phone?: string | null}
): DuplicateKey[] {
  const name = normaliseName(person.name);
  if (!name) return [];
  const keys: DuplicateKey[] = [];
  if (person.birthDate) keys.push({kind: "birthDate", key: hash([name, "b", person.birthDate])});
  if (contact.email) keys.push({kind: "email", key: hash([name, "e", contact.email.trim().toLowerCase()])});
  if (contact.phone) keys.push({kind: "phone", key: hash([name, "p", contact.phone.trim()])});
  return keys;
}
