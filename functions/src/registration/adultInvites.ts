import {normaliseEmail} from "../mail/outbox";
import {ageOn} from "../imports/plan";

/**
 * Inviting another adult of a group (Spec #233 Req 43-46; #251), the pure
 * rules. An invite is `groupInvites/{inviteId}` under the event (server
 * only): `registrationId`, `groupId`, `participantId`, `method` (`email`
 * or `phone`), `email` or `phone` (E.164), `invitedBy`, `createdAt`,
 * `expiresAt` (milliseconds) and `status` (`pending`, `accepted`, or
 * `replaced` once another invite for the same person is sent).
 */

export const INVITE_DAYS = 14;

/** Only adults in the group without an account yet (Req 45). */
export function isInvitable(
  person: {isChild?: unknown; uid?: unknown; status?: unknown; registrationStatus?: unknown},
  details: {birthDate?: unknown},
  firstDay: string
): boolean {
  if (person.isChild === true || typeof person.uid === "string") return false;
  if (person.status === "cancelled" || person.registrationStatus === "cancelled") return false;
  // 18 or over on the event's first day, when the birth date is known.
  if (typeof details.birthDate === "string" && /^\d{4}-\d{2}-\d{2}$/.test(details.birthDate)) {
    return ageOn(details.birthDate, firstDay) >= 18;
  }
  return true;
}

export type InviteState = "pending" | "expired" | "accepted" | "replaced";

export function inviteState(invite: {status?: unknown; expiresAt?: unknown}, now: number): InviteState {
  if (invite.status === "accepted") return "accepted";
  if (invite.status === "replaced") return "replaced";
  return typeof invite.expiresAt === "number" && now < invite.expiresAt ? "pending" : "expired";
}

/**
 * Whether the signed-in account is the one the invite was sent to: that
 * verified email (from an email link, Google or Apple), or that phone
 * number (from a texted code).
 */
export function inviteMatches(
  invite: {method?: unknown; email?: unknown; phone?: unknown},
  token: {email?: unknown; email_verified?: unknown; phone_number?: unknown}
): boolean {
  if (invite.method === "email") {
    const email = token.email_verified === true ? normaliseEmail(token.email) : null;
    return email !== null && email === invite.email;
  }
  if (invite.method === "phone") {
    return typeof token.phone_number === "string" && token.phone_number === invite.phone;
  }
  return false;
}

/** The event's first day, `YYYY-MM-DD`: its stored date, or the day in its zone. */
export function firstDayOf(
  event: {startDate: number | null; dateOnly: boolean; timeZone: string},
  now = Date.now()
): string {
  const at = new Date(event.startDate ?? now);
  if (event.dateOnly) return at.toISOString().slice(0, 10);
  return new Intl.DateTimeFormat("en-CA", {
    timeZone: event.timeZone, year: "numeric", month: "2-digit", day: "2-digit",
  }).format(at);
}
