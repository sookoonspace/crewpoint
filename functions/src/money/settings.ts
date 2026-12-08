/**
 * An event's money settings (Spec #321 Req 1, 3, 15, 44; Technical Decision
 * 1; #325), kept in `settings.money` and written only by
 * `saveMoneySettings`. Pure, so the callable, templates and tests share one
 * set of checks. The app reads the same shape in
 * `lib/app/features/money/domain/money_settings.dart`.
 *
 * Amounts are whole cents in the event's currency, and dates are
 * milliseconds since the epoch, as the app mirrors settings as JSON.
 */
import {LocalText} from "../registration/settings";

export interface PriceTier {
  /** Prices in this tier apply to people added on or before this time. */
  until: number;
  /** For example "Early-bird", shown with the price summary. */
  label: LocalText;
  /** Prices by category that replace the usual ones in this tier. */
  byCategory: Record<string, number>;
}

export interface MoneyPrices {
  /** A price per person by category ID. */
  byCategory: Record<string, number>;
  /** For someone with no category; none means $0. */
  uncategorised: number | null;
  /** A flat price per group. */
  perGroup: number | null;
  /** The most a group pays for its people and group price. */
  groupCap: number | null;
  /** Date tiers, earliest first. */
  tiers: PriceTier[];
  /** A price per person by sign-up session ID, outside the cap. */
  addOns: Record<string, number>;
}

export interface MoneyMethods {
  card: {on: boolean};
  zelle: {on: boolean; to: string; name: string};
  check: {on: boolean; payee: string; address: string};
  cash: {on: boolean};
  atCheckIn: {on: boolean};
}

export type MoneyMethod = keyof MoneyMethods;
export const MONEY_METHODS: readonly MoneyMethod[] = ["card", "zelle", "check", "cash", "atCheckIn"];

export interface RefundPolicy {
  /** The share of the fee refunded until each date, earliest first. */
  steps: {until: number; percent: number}[];
  /** The share refunded after the last date. */
  afterPercent: number;
  /** Whether the card company's fee is kept back. */
  keepCardFee: boolean;
}

export interface ReceiptDetails {
  legalName: string;
  address: string;
  /** The US Employer Identification Number, `12-3456789`, or empty. */
  ein: string;
  /** A 501(c)(3) organization adds the tax wording to receipts. */
  charity501c3: boolean;
  /** Receipt numbers start with it, for example `DGC-2027`. */
  prefix: string;
}

export interface MoneySettings {
  prices: MoneyPrices;
  methods: MoneyMethods;
  /** Offers "Add $X to help cover processing fees" on Review. */
  processingHelp: boolean;
  /** Places are held only while a card payment finishes. */
  paymentToConfirm: boolean;
  /** When payment is due, or none. */
  payBy: number | null;
  partPayments: {on: boolean; minimum: number};
  donation: {on: boolean; heading: LocalText | null; note: LocalText | null; suggested: number[]};
  /** None until the organizer sets one. */
  refundPolicy: RefundPolicy | null;
  receipt: ReceiptDetails;
}

/** The ways to pay a template may switch on, and nothing else. */
export interface TemplateMoney {
  methods?: Partial<Record<MoneyMethod, boolean>>;
}

export const DEFAULT_MONEY: MoneySettings = {
  prices: {byCategory: {}, uncategorised: null, perGroup: null, groupCap: null, tiers: [], addOns: {}},
  methods: {
    card: {on: false},
    zelle: {on: false, to: "", name: ""},
    check: {on: false, payee: "", address: ""},
    cash: {on: false},
    atCheckIn: {on: false},
  },
  processingHelp: false,
  paymentToConfirm: false,
  payBy: null,
  partPayments: {on: false, minimum: 0},
  donation: {on: false, heading: null, note: null, suggested: []},
  refundPolicy: null,
  receipt: {legalName: "", address: "", ein: "", charity501c3: false, prefix: ""},
};

/**
 * Currencies money can be set in (Req 3): among those the app offers, the
 * ones with two decimal places that Stripe takes. JPY has no cents.
 */
export const MONEY_CURRENCIES = ["USD", "EUR", "GBP", "CAD", "AUD", "INR"];

/** Whether an event in this currency may have money; no currency is USD. */
export function moneyCurrencySupported(currency: unknown): boolean {
  return MONEY_CURRENCIES.includes(typeof currency === "string" ? currency : "USD");
}

/** The highest single amount, $100,000. */
export const MAX_AMOUNT = 10_000_000;
const MAX_TIERS = 10;
const MAX_STEPS = 10;
const MAX_SUGGESTED = 6;

export interface MoneyContext {
  categoryIds: string[];
  sessionIds: string[];
}

/** Why settings were refused, in words an organizer can act on. */
export class MoneySettingsError extends Error {}

function fail(message: string): never {
  throw new MoneySettingsError(message);
}

type Obj = Record<string, unknown>;
const obj = (raw: unknown): Obj =>
  raw && typeof raw === "object" && !Array.isArray(raw) ? raw as Obj : {};

function amount(raw: unknown, what: string): number {
  if (typeof raw !== "number" || !Number.isInteger(raw) || raw < 0 || raw > MAX_AMOUNT) {
    fail(`The ${what} amount must be between $0 and $100,000.`);
  }
  return raw;
}

function optionalAmount(raw: unknown, what: string): number | null {
  return raw === null || raw === undefined ? null : amount(raw, what);
}

function date(raw: unknown, what: string): number {
  if (typeof raw !== "number" || !Number.isFinite(raw)) fail(`The ${what} must be a date.`);
  return Math.trunc(raw);
}

function text(raw: unknown, max: number, what: string): string {
  if (raw === undefined || raw === null) return "";
  if (typeof raw !== "string") fail(`The ${what} must be text.`);
  const t = raw.trim();
  if (t.length > max) fail(`The ${what} must be at most ${max} characters.`);
  return t;
}

/** English is required; Gujarati alone is dropped. */
function localText(raw: unknown, max: number, what: string): LocalText | null {
  const o = obj(raw);
  const en = text(o.en, max, what);
  if (!en) return null;
  const gu = text(o.gu, max, `${what} in Gujarati`);
  return gu ? {en, gu} : {en};
}

function byId(raw: unknown, ids: string[], kind: string, what: string): Record<string, number> {
  const out: Record<string, number> = {};
  for (const [id, value] of Object.entries(obj(raw))) {
    if (!ids.includes(id)) fail(`There is no ${kind} "${id}".`);
    out[id] = amount(value, what);
  }
  return out;
}

function ascending(dates: number[], what: string): void {
  for (let i = 1; i < dates.length; i++) {
    if (dates[i] <= dates[i - 1]) fail(`The ${what} must be in date order.`);
  }
}

function percent(raw: unknown): number {
  if (typeof raw !== "number" || !Number.isInteger(raw) || raw < 0 || raw > 100) {
    fail("A refund percent must be a whole number from 0 to 100.");
  }
  return raw;
}

function parsePrices(raw: unknown, ctx: MoneyContext): MoneyPrices {
  const p = obj(raw);
  const tiersRaw = p.tiers === undefined || p.tiers === null ? [] : p.tiers;
  if (!Array.isArray(tiersRaw)) fail("Price tiers must be a list.");
  if (tiersRaw.length > MAX_TIERS) fail(`At most ${MAX_TIERS} price tiers.`);
  const tiers = tiersRaw.map((t): PriceTier => {
    const tier = obj(t);
    const label = localText(tier.label, 40, "tier name");
    if (!label) fail("Each price tier needs a name.");
    return {
      until: date(tier.until, "tier end date"),
      label,
      byCategory: byId(tier.byCategory, ctx.categoryIds, "category", "tier"),
    };
  });
  ascending(tiers.map((t) => t.until), "price tiers");
  return {
    byCategory: byId(p.byCategory, ctx.categoryIds, "category", "category price"),
    uncategorised: optionalAmount(p.uncategorised, "no-category price"),
    perGroup: optionalAmount(p.perGroup, "group price"),
    groupCap: optionalAmount(p.groupCap, "group cap"),
    tiers,
    addOns: byId(p.addOns, ctx.sessionIds, "session", "add-on"),
  };
}

function parseMethods(raw: unknown): MoneyMethods {
  const m = obj(raw);
  const on = (key: MoneyMethod) => obj(m[key]).on === true;
  const zelle = obj(m.zelle);
  const check = obj(m.check);
  const methods: MoneyMethods = {
    card: {on: on("card")},
    zelle: {on: on("zelle"), to: text(zelle.to, 100, "Zelle email or phone"), name: text(zelle.name, 100, "Zelle name")},
    check: {
      on: on("check"),
      payee: text(check.payee, 100, "check payee"),
      address: text(check.address, 300, "check mailing address"),
    },
    cash: {on: on("cash")},
    atCheckIn: {on: on("atCheckIn")},
  };
  if (methods.zelle.on && (!methods.zelle.to || !methods.zelle.name)) {
    fail("Zelle needs the email or phone to send to and the name it shows.");
  }
  if (methods.check.on && (!methods.check.payee || !methods.check.address)) {
    fail("Paying by check needs who to make it out to and where to mail it.");
  }
  return methods;
}

function parseDonation(raw: unknown): MoneySettings["donation"] {
  const d = obj(raw);
  const suggestedRaw = d.suggested === undefined || d.suggested === null ? [] : d.suggested;
  if (!Array.isArray(suggestedRaw)) fail("Suggested amounts must be a list.");
  if (suggestedRaw.length > MAX_SUGGESTED) fail("At most six suggested amounts.");
  const suggested = [...new Set(suggestedRaw.map((a) => {
    const n = amount(a, "suggested donation");
    if (n === 0) fail("A suggested donation amount must be above $0.");
    return n;
  }))].sort((a, b) => a - b);
  const donation = {
    on: d.on === true,
    heading: localText(d.heading, 80, "donation heading"),
    note: localText(d.note, 500, "donation note"),
    suggested,
  };
  if (donation.on && !donation.heading) fail("The donation box needs a heading.");
  return donation;
}

function parseRefundPolicy(raw: unknown): RefundPolicy | null {
  if (raw === null || raw === undefined) return null;
  const r = obj(raw);
  const stepsRaw = r.steps === undefined || r.steps === null ? [] : r.steps;
  if (!Array.isArray(stepsRaw)) fail("Refund steps must be a list.");
  if (stepsRaw.length > MAX_STEPS) fail(`At most ${MAX_STEPS} refund steps.`);
  const steps = stepsRaw.map((s) => {
    const step = obj(s);
    return {until: date(step.until, "refund date"), percent: percent(step.percent)};
  });
  ascending(steps.map((s) => s.until), "refund steps");
  return {steps, afterPercent: percent(r.afterPercent ?? 0), keepCardFee: r.keepCardFee === true};
}

const EIN = /^\d{2}-\d{7}$/;
const PREFIX = /^[A-Z0-9][A-Z0-9-]{0,19}$/;

function parseReceipt(raw: unknown): ReceiptDetails {
  const r = obj(raw);
  const receipt = {
    legalName: text(r.legalName, 150, "legal name"),
    address: text(r.address, 300, "organization address"),
    ein: text(r.ein, 10, "EIN"),
    charity501c3: r.charity501c3 === true,
    prefix: text(r.prefix, 20, "receipt prefix").toUpperCase(),
  };
  if (receipt.ein && !EIN.test(receipt.ein)) fail("The EIN must look like 12-3456789.");
  if (receipt.prefix && !PREFIX.test(receipt.prefix)) {
    fail("The receipt prefix uses letters, numbers and hyphens, up to 20, starting with a letter or number.");
  }
  if (receipt.charity501c3 && (!receipt.legalName || !receipt.ein)) {
    fail("A 501(c)(3) receipt needs the organization's legal name and EIN.");
  }
  return receipt;
}

/** Checks settings sent by an organizer and returns them complete. */
export function parseMoneySettings(raw: unknown, ctx: MoneyContext): MoneySettings {
  const s = obj(raw);
  const part = obj(s.partPayments);
  const partPayments = {
    on: part.on === true,
    minimum: part.minimum === undefined ? 0 : amount(part.minimum, "minimum part payment"),
  };
  if (partPayments.on && partPayments.minimum < 1) fail("Part payments need a minimum above $0.");
  return {
    prices: parsePrices(s.prices, ctx),
    methods: parseMethods(s.methods),
    processingHelp: s.processingHelp === true,
    paymentToConfirm: s.paymentToConfirm === true,
    payBy: s.payBy === null || s.payBy === undefined ? null : date(s.payBy, "pay-by date"),
    partPayments,
    donation: parseDonation(s.donation),
    refundPolicy: parseRefundPolicy(s.refundPolicy),
    receipt: parseReceipt(s.receipt),
  };
}

/** Whether any price is set, a $0 one included (Req 3). */
export function hasPrices(settings: MoneySettings): boolean {
  const p = settings.prices;
  return Object.keys(p.byCategory).length > 0 ||
    p.uncategorised !== null ||
    p.perGroup !== null ||
    p.tiers.length > 0 ||
    Object.keys(p.addOns).length > 0;
}

/**
 * An event's settings as stored, completed with the template's ways to pay
 * where the event has not chosen its own, then the platform's defaults.
 * Stored settings were checked when saved, so they are read as they are.
 */
export function withMoneyDefaults(stored: unknown, template: TemplateMoney | undefined): MoneySettings {
  const s = obj(stored);
  const storedMethods = obj(s.methods);
  const methods = {...DEFAULT_MONEY.methods} as Record<MoneyMethod, {on: boolean}>;
  for (const key of MONEY_METHODS) {
    const own = storedMethods[key];
    methods[key] = own !== undefined ?
      {...DEFAULT_MONEY.methods[key], ...obj(own), on: obj(own).on === true} :
      {...DEFAULT_MONEY.methods[key], on: template?.methods?.[key] === true};
  }
  return {
    ...DEFAULT_MONEY,
    ...(s as Partial<MoneySettings>),
    prices: {...DEFAULT_MONEY.prices, ...obj(s.prices)} as MoneyPrices,
    methods: methods as unknown as MoneyMethods,
    partPayments: {...DEFAULT_MONEY.partPayments, ...obj(s.partPayments)} as MoneySettings["partPayments"],
    donation: {...DEFAULT_MONEY.donation, ...obj(s.donation)} as MoneySettings["donation"],
    refundPolicy: (s.refundPolicy ?? null) as RefundPolicy | null,
    receipt: {...DEFAULT_MONEY.receipt, ...obj(s.receipt)} as ReceiptDetails,
  };
}

/**
 * A template's money part (Req 15): only which ways to pay are on, as yes
 * or no. Prices, amounts and payment details are the organizer's.
 */
export function validateTemplateMoney(raw: unknown): void {
  const t = obj(raw);
  for (const key of Object.keys(t)) {
    if (key !== "methods") fail(`A template sets only ways to pay, not "${key}".`);
  }
  for (const [key, value] of Object.entries(obj(t.methods))) {
    if (!(MONEY_METHODS as readonly string[]).includes(key)) fail(`There is no way to pay "${key}".`);
    if (typeof value !== "boolean") fail(`A template turns "${key}" on or off only.`);
  }
}
