/**
 * Personal RSVP links (Spec #233 Req 47-49, 4a; #252): the pure rules.
 * Each guest on a group's link answers Yes, No or Maybe; `notAnswered`
 * marks someone invited by a link who has not answered yet. Yes counts like
 * a submitted registration, Maybe is counted apart and No nowhere. Extra
 * guests, up to the party's allowance, are added by name or as "Guest of"
 * someone, and count like invited guests.
 */

export type RsvpAnswer = "yes" | "no" | "maybe";
export type RsvpState = RsvpAnswer | "notAnswered";

export const RSVP_ANSWERS: readonly RsvpAnswer[] = ["yes", "no", "maybe"];

export interface RsvpCounts {
  yes: number;
  maybe: number;
  no: number;
  notAnswered: number;
}

/** Someone in the party: an invited guest, or an extra guest of one. */
export interface RsvpGuest {
  id: string;
  name: string;
  /** The invited guest an extra guest came with; null for invited guests. */
  guestOf: string | null;
  rsvp?: unknown;
}

export interface RsvpExtra {
  /** An extra guest already saved; null for one added now. */
  id: string | null;
  name: string;
  guestOf: string;
}

export interface RsvpPlan {
  /** Where the answers need checking, as `guests.{id}` or `extras.{i}.…`. */
  problems: string[];
  /** Each invited guest's answer given now, by ID. */
  answers: Record<string, RsvpAnswer>;
  /** Extra guests to keep or add, in order. */
  extras: RsvpExtra[];
  /** Saved extra guests left out, to remove. */
  removed: string[];
  /** Places the party takes: invited guests saying Yes, and every extra. */
  yes: number;
}

const isRecord = (v: unknown): v is Record<string, unknown> =>
  typeof v === "object" && v !== null && !Array.isArray(v);

/**
 * What a save on a personal link changes (Req 47, 49): the answers given
 * for the party's invited guests (an invited guest left out keeps theirs),
 * and its extra guests, each named (the app names one "Guest of …" when
 * the name is unknown) and with an invited guest who is coming, at most
 * [allowance] of them. Extras saved before and not sent are removed.
 */
export function planRsvp({guests, answers: rawAnswers, extras: rawExtras, allowance}: {
  guests: RsvpGuest[];
  answers: unknown;
  extras: unknown;
  allowance: number;
}): RsvpPlan {
  const problems: string[] = [];
  const invited = new Map(guests.filter((g) => g.guestOf === null).map((g) => [g.id, g]));
  const answers: Record<string, RsvpAnswer> = {};
  for (const [id, value] of Object.entries(isRecord(rawAnswers) ? rawAnswers : {})) {
    if (!invited.has(id) || !RSVP_ANSWERS.includes(value as RsvpAnswer)) {
      problems.push(`guests.${id}`);
      continue;
    }
    answers[id] = value as RsvpAnswer;
  }
  const answerOf = (id: string) => answers[id] ?? invited.get(id)?.rsvp;
  const saved = new Set(guests.filter((g) => g.guestOf !== null).map((g) => g.id));
  const list = Array.isArray(rawExtras) ? rawExtras : [];
  if (list.length > Math.max(0, allowance)) problems.push("extras");
  const extras: RsvpExtra[] = list.map((raw, i) => {
    const e = isRecord(raw) ? raw : {};
    const id = typeof e.id === "string" && e.id ? e.id : null;
    if (id !== null && !saved.has(id)) problems.push(`extras.${i}.id`);
    const name = typeof e.name === "string" ? e.name.trim().replace(/\s+/g, " ") : "";
    if (!name || name.length > 120) problems.push(`extras.${i}.name`);
    const guestOf = typeof e.guestOf === "string" ? e.guestOf : "";
    if (!invited.has(guestOf) || answerOf(guestOf) !== "yes") problems.push(`extras.${i}.guestOf`);
    return {id, name, guestOf};
  });
  const kept = new Set(extras.map((e) => e.id));
  const removed = [...saved].filter((id) => !kept.has(id));
  const yes = [...invited.keys()].filter((id) => answerOf(id) === "yes").length + extras.length;
  return {problems, answers, extras, removed, yes};
}

/** Active people by their RSVP; anyone with none is not on a link. */
export function rsvpCounts(people: Array<{rsvp?: unknown; status?: unknown}>): RsvpCounts {
  const counts: RsvpCounts = {yes: 0, maybe: 0, no: 0, notAnswered: 0};
  for (const p of people) {
    if (p.status === "cancelled") continue;
    if (p.rsvp === "yes" || p.rsvp === "maybe" || p.rsvp === "no" || p.rsvp === "notAnswered") {
      counts[p.rsvp]++;
    }
  }
  return counts;
}

/** How far a personal link has got (Req 13b). */
export type RsvpDelivery = "notSent" | "sent" | "opened" | "answered";

/**
 * A link's delivery state from its times: Answered once answered, else
 * Opened once opened, else Sent once an invitation or reminder was queued,
 * else Not sent. Mirrored by `RsvpDelivery.of` in the app.
 */
export function deliveryState(link: {sentAt?: unknown; openedAt?: unknown; answeredAt?: unknown}): RsvpDelivery {
  if (link.answeredAt != null) return "answered";
  if (link.openedAt != null) return "opened";
  if (link.sentAt != null) return "sent";
  return "notSent";
}
