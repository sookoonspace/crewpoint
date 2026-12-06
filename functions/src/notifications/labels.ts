import defaults from "../shared/label_defaults.json";

type Concept = keyof typeof defaults;
type Form = "one" | "other";

/** The languages an event's words come in (Spec #233 Req 58). */
export type LabelLanguage = "en" | "gu";

function custom(label: unknown, form: Form): string | null {
  if (typeof label !== "object" || label === null) return null;
  const text = (label as Record<string, unknown>)[form];
  return typeof text === "string" && text.trim().length > 0 ? text.trim() : null;
}

/** The organizer's word in one language, either form, or null. */
function either(label: unknown, form: Form): string | null {
  const otherForm: Form = form === "one" ? "other" : "one";
  return custom(label, form) ?? custom(label, otherForm);
}

/**
 * An event's word for a concept, or the default from the file the app also
 * reads (Req 20). Used for message text, so it matches what screens show.
 *
 * In Gujarati (Req 58) the organizer's Gujarati word comes first, then their
 * English word (where Gujarati is missing, English shows), then the Gujarati
 * default. A label is `{one, other, gu: {one, other}}`.
 */
export function resolveLabel(
  labels: Record<string, unknown> | undefined,
  concept: Concept,
  form: Form,
  language: LabelLanguage = "en"
): string {
  const label = labels?.[concept];
  if (language === "gu") {
    const gu = typeof label === "object" && label !== null ?
      (label as Record<string, unknown>).gu : undefined;
    return either(gu, form) ?? either(label, form) ?? defaults[concept].gu[form];
  }
  return either(label, form) ?? defaults[concept][form];
}
