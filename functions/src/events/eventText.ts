/**
 * The event's name and description in Gujarati (Spec #233 Req 58; #254),
 * kept on the event as `translations: {gu: {title, description}}`. Only
 * the Gujarati that is there: an empty one is left out, so English shows.
 */
export interface EventGujarati {
  title?: string;
  description?: string;
}

const filled = (v: unknown): string | null =>
  typeof v === "string" && v.trim() !== "" ? v : null;

/** What [event] says in Gujarati, or null when it says nothing. */
export function eventGujarati(event: FirebaseFirestore.DocumentData | undefined): EventGujarati | null {
  const gu = event?.translations?.gu;
  if (typeof gu !== "object" || gu === null) return null;
  const title = filled(gu.title);
  const description = filled(gu.description);
  if (!title && !description) return null;
  return {...(title ? {title} : {}), ...(description ? {description} : {})};
}

/** The event's name in [language]: Gujarati when given, else English. */
export function eventTitleIn(event: FirebaseFirestore.DocumentData | undefined, language: string): string {
  const english = typeof event?.title === "string" ? event.title : "";
  return language === "gu" ? eventGujarati(event)?.title ?? english : english;
}
