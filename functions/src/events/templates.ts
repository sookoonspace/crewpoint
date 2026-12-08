/**
 * System templates (Req 62): data only, kept in the app's
 * `assets/templates/` and copied to `functions/templates/` by
 * `npm run gen:templates`, so no environment needs seeding. Each sets
 * modules, labels, roles, fields, categories, the attendance policy and
 * expense access. `createEvent` copies one into a new event, so a later
 * template version never changes an existing event.
 *
 * Event-specific words live only in these files (Req 2).
 */
import {readFileSync} from "fs";
import {fieldGujarati} from "../registration/fieldText";
import {MoneySettingsError, TemplateMoney, validateTemplateMoney} from "../money/settings";
import {join} from "path";
import labelDefaults from "../shared/label_defaults.json";
import {PERMISSIONS, PRESET_ROLES} from "./permissions";
import {
  PartialRegistration, RegistrationSettingsError, parseRegistrationSettings,
} from "../registration/settings";

export interface TemplateField {
  id: string;
  label: string;
  type: string;
  options: string[];
  required: boolean;
  scope: string;
  visibility: string;
  order: number;
  /** The question and its choices in Gujarati (Spec #233 Req 58). */
  gu?: {label?: string; options?: string[]};
}

export interface EventTemplate {
  id: string;
  version: number;
  name: Record<string, string>;
  description: Record<string, string>;
  icon: string;
  fastPath: boolean;
  modules: Record<string, boolean>;
  labels: Record<string, {one?: string; other?: string}>;
  settings: {
    attendancePolicy: string;
    expenseAccess: {mode: string; roleIds?: string[]; uids?: string[]};
    categories: {id: string; name: string; minAge?: number; maxAge?: number; isChild?: boolean}[];
    /** Registration defaults (Spec #233 Req 8, 60), with no dates or slug. */
    registration?: PartialRegistration;
    /** Which ways to pay are on (Spec #321 Req 15); never prices or amounts. */
    money?: TemplateMoney;
  };
  fields: TemplateField[];
  /**
   * Roles for this kind of event: a preset renamed (`{name, base}`), or,
   * in a saved template, a role with its own `permissions`.
   */
  roles: Record<string, TemplateRole>;
  /** In a saved template, the system template it began from. */
  baseTemplateId?: string;
}

export interface TemplateRole {
  name: string;
  base?: string;
  permissions?: string[];
}

/** The permissions a template role gives. */
export function rolePermissions(role: TemplateRole): string[] {
  return role.permissions ? [...role.permissions] : [...PRESET_ROLES[role.base!].permissions];
}

const DIR = join(__dirname, "..", "..", "templates");
const MODULES = ["tasks", "budget", "chat", "schedule"];
const POLICIES = ["arrivalToDeparture", "invitedOnly", "everyone", "bySession"];
const ACCESS = ["everyone", "involved", "selected"];
const FIELD_TYPES = ["text", "number", "date", "singleChoice", "multiChoice", "yesNo"];

function fail(what: string): never {
  throw new Error(`Template ${what} is not valid.`);
}

/** Throws when [t] is not a well-formed template. */
export function validateTemplate(t: EventTemplate | null): EventTemplate {
  if (!t || typeof t.id !== "string" || !Number.isInteger(t.version)) fail("header");
  for (const [m, on] of Object.entries(t.modules ?? {})) {
    if (!MODULES.includes(m) || typeof on !== "boolean") fail(`module ${m}`);
  }
  const concepts = Object.keys(labelDefaults);
  for (const [c, forms] of Object.entries(t.labels ?? {})) {
    if (!concepts.includes(c) || typeof forms !== "object") fail(`label ${c}`);
  }
  const ids = new Set<string>();
  for (const f of t.fields ?? []) {
    if (!f.id || ids.has(f.id) || !f.label || !FIELD_TYPES.includes(f.type) ||
      !Array.isArray(f.options) || !["participant", "group"].includes(f.scope) ||
      !["standard", "private"].includes(f.visibility)) {
      fail(`field ${f.id}`);
    }
    ids.add(f.id);
  }
  if (!POLICIES.includes(t.settings?.attendancePolicy)) fail("attendance policy");
  if (!ACCESS.includes(t.settings?.expenseAccess?.mode)) fail("expense access");
  for (const c of t.settings?.categories ?? []) {
    if (!c.id || !c.name) fail("category");
  }
  for (const [roleId, role] of Object.entries(t.roles ?? {})) {
    const known = role.permissions ?
      Array.isArray(role.permissions) &&
        role.permissions.every((p) => (PERMISSIONS as readonly string[]).includes(p)) :
      Boolean(role.base && PRESET_ROLES[role.base]);
    if (roleId === "owner" || !role.name || !known) fail(`role ${roleId}`);
  }
  if (t.settings.registration !== undefined) {
    const roles: Record<string, string[]> = Object.fromEntries(
      Object.entries(PRESET_ROLES).map(([id, r]) => [id, [...r.permissions]]));
    for (const [roleId, role] of Object.entries(t.roles ?? {})) roles[roleId] = rolePermissions(role);
    try {
      parseRegistrationSettings(t.settings.registration, {
        fields: (t.fields ?? []).map((f) => ({id: f.id, type: f.type, options: f.options})),
        categoryIds: (t.settings.categories ?? []).map((c) => c.id),
        roles,
      });
    } catch (e) {
      if (e instanceof RegistrationSettingsError) fail(`registration (${e.message})`);
      throw e;
    }
  }
  if (t.settings.money !== undefined) {
    try {
      validateTemplateMoney(t.settings.money);
    } catch (e) {
      if (e instanceof MoneySettingsError) fail(`money (${e.message})`);
      throw e;
    }
  }
  return t;
}

export const SYSTEM_TEMPLATE_IDS: string[] =
  JSON.parse(readFileSync(join(DIR, "index.json"), "utf8")).templates;

const cache = new Map<string, EventTemplate>();

/** The system template [id], checked, or null when there is none. */
export function systemTemplate(id: string): EventTemplate | null {
  if (!SYSTEM_TEMPLATE_IDS.includes(id)) return null;
  let t = cache.get(id);
  if (!t) {
    t = validateTemplate(JSON.parse(readFileSync(join(DIR, `${id}.json`), "utf8")));
    cache.set(id, t);
  }
  return t;
}

/**
 * The registration configuration a saved template keeps (#239): everything
 * but dates and the slug, which belong to one event.
 */
function savedRegistration(stored: Record<string, unknown>): PartialRegistration {
  const kept = {...stored} as Record<string, unknown>;
  for (const key of ["deadline", "laterNoteFrom", "slug"]) delete kept[key];
  // A replacement note means nothing without its date.
  delete kept.laterNote;
  return kept as PartialRegistration;
}

/**
 * A saved template from an event's configuration (Req 65): modules, labels,
 * the attendance policy, categories, expense access by role, fields and
 * changed roles. Never people (named people in expense access are dropped),
 * money, messages, dates, venues or the title.
 */
export function templateFromEvent({id, name, event, fields, roles}: {
  id: string;
  name: string;
  event: FirebaseFirestore.DocumentData;
  fields: TemplateField[];
  roles: Record<string, {name?: string; permissions?: string[]; preset?: boolean}>;
}): EventTemplate {
  const settings = event.settings ?? {};
  const access = settings.expenseAccess ?? {mode: "everyone"};
  const base = systemTemplate(String(event.templateId ?? "blank"));
  return validateTemplate({
    id,
    version: 1,
    name: {en: name},
    description: {en: ""},
    icon: base?.icon ?? "add",
    fastPath: base?.fastPath ?? false,
    baseTemplateId: base?.id ?? "blank",
    modules: {...(event.modules ?? {})},
    labels: {...(event.labels ?? {})},
    settings: {
      attendancePolicy: settings.attendancePolicy ?? "everyone",
      expenseAccess: access.mode === "selected" ?
        {mode: "selected", roleIds: [...(access.roleIds ?? [])], uids: []} :
        {mode: access.mode ?? "everyone"},
      categories: [...(settings.categories ?? [])],
      ...(settings.registration ? {registration: savedRegistration(settings.registration)} : {}),
    },
    fields: fields.map((f) => ({
      id: f.id, label: f.label, type: f.type, options: f.options ?? [],
      required: f.required === true, scope: f.scope, visibility: f.visibility, order: f.order ?? 0,
      ...(fieldGujarati(f.gu) ? {gu: fieldGujarati(f.gu)!} : {}),
    })),
    roles: Object.fromEntries(
      Object.entries(roles)
        .filter(([roleId, r]) => roleId !== "owner" && !r.preset && r.name)
        .map(([roleId, r]) => [roleId, {name: r.name!, permissions: [...(r.permissions ?? [])]}])),
  });
}
