/**
 * A question's Gujarati wording for the guest views (Spec #233 Req 58):
 * `{label?, options?}` with choices by position in `options`, or null when
 * none was typed. Answers keep the English choice.
 */
export function fieldGujarati(raw: unknown): {label?: string; options?: string[]} | null {
  if (typeof raw !== "object" || raw === null) return null;
  const gu = raw as Record<string, unknown>;
  const label = typeof gu.label === "string" && gu.label.trim() ? gu.label.trim() : undefined;
  const options = Array.isArray(gu.options) ?
    gu.options.map((o) => (typeof o === "string" ? o.trim() : "")) :
    undefined;
  if (!label && !options?.some((o) => o)) return null;
  return {...(label ? {label} : {}), ...(options ? {options} : {})};
}
