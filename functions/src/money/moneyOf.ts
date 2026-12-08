import {systemTemplate} from "../events/templates";
import {MONEY_METHODS, MoneyMethod, MoneySettings, hasPrices, withMoneyDefaults} from "./settings";

/**
 * An event's money settings, with ways to pay it has not chosen taken from
 * its template, then the platform's defaults (Spec #321 Req 15). Pure: no
 * Firestore, so public views can use it.
 */
export function moneyOf(event: FirebaseFirestore.DocumentData | undefined): MoneySettings {
  const template = systemTemplate(String(event?.templateId ?? "blank"));
  return withMoneyDefaults(event?.settings?.money, template?.settings.money);
}

/**
 * The ways to pay families are offered, in order (Req 15): none while the
 * event has no prices, and card only while its Stripe account is Ready.
 */
export function waysToPay(money: MoneySettings, cardReady: boolean): MoneyMethod[] {
  if (!hasPrices(money)) return [];
  return MONEY_METHODS.filter((m) => money.methods[m].on && (m !== "card" || cardReady));
}

/** A category as a price summary names it. */
export interface PricedCategory {
  id: string;
  name: string;
  minAge?: number;
  maxAge?: number;
}

/**
 * What the public event page needs for its price summary (Req 12): the
 * prices with each category's name and ages, in the event's currency.
 * Null without prices. Never a payment detail or anyone's money.
 */
export function publicPricesOf(event: FirebaseFirestore.DocumentData): {
  currency: string;
  prices: MoneySettings["prices"];
  categories: PricedCategory[];
} | null {
  const money = moneyOf(event);
  if (!hasPrices(money)) return null;
  const categories = (Array.isArray(event.settings?.categories) ? event.settings.categories : [])
    .filter((c: {id?: unknown}) => typeof c?.id === "string")
    .map((c: {id: string; name?: unknown; minAge?: unknown; maxAge?: unknown}) => ({
      id: c.id,
      name: String(c.name ?? ""),
      ...(typeof c.minAge === "number" ? {minAge: c.minAge} : {}),
      ...(typeof c.maxAge === "number" ? {maxAge: c.maxAge} : {}),
    }));
  return {currency: typeof event.currency === "string" ? event.currency : "USD", prices: money.prices, categories};
}

/**
 * What the registration form needs (Req 13): the price rules, the ways to
 * pay with Zelle and check details (card only while Stripe is Ready), the
 * donation box, help with processing fees, part payments, the pay-by date
 * and the refund policy. Null without prices. Never the receipt details.
 */
export function formMoneyOf(event: FirebaseFirestore.DocumentData, cardReady: boolean): {
  currency: string;
  prices: MoneySettings["prices"];
  methods: MoneyMethod[];
  zelle: {to: string; name: string} | null;
  check: {payee: string; address: string} | null;
  donation: MoneySettings["donation"];
  processingHelp: boolean;
  partPayments: MoneySettings["partPayments"];
  payBy: number | null;
  refundPolicy: MoneySettings["refundPolicy"];
} | null {
  const money = moneyOf(event);
  if (!hasPrices(money)) return null;
  const methods = waysToPay(money, cardReady);
  return {
    currency: typeof event.currency === "string" ? event.currency : "USD",
    prices: money.prices,
    methods,
    zelle: methods.includes("zelle") ? {to: money.methods.zelle.to, name: money.methods.zelle.name} : null,
    check: methods.includes("check") ?
      {payee: money.methods.check.payee, address: money.methods.check.address} : null,
    donation: money.donation,
    processingHelp: money.processingHelp,
    partPayments: money.partPayments,
    payBy: money.payBy,
    refundPolicy: money.refundPolicy,
  };
}

/**
 * The price summary in English (Req 12), as the app's `priceSummary` words
 * it, for the server-rendered first page: for example "$150 per Adult
 * (18+), Child (up to 17) free; Early-bird until Mar 1: $125 per Adult
 * (18+)". [group] is the event's word for a group, lower case.
 */
export function priceSummaryEn(
  price: NonNullable<ReturnType<typeof publicPricesOf>>,
  group: string,
  timeZone: string
): string {
  const money = (cents: number) => new Intl.NumberFormat("en-US", {
    style: "currency", currency: price.currency,
    minimumFractionDigits: cents % 100 === 0 ? 0 : 2, maximumFractionDigits: cents % 100 === 0 ? 0 : 2,
  }).format(cents / 100);
  const who = (c: PricedCategory) => {
    const ages = c.minAge !== undefined && c.maxAge !== undefined ? `${c.minAge}–${c.maxAge}` :
      c.minAge !== undefined ? `${c.minAge}+` : c.maxAge !== undefined ? `up to ${c.maxAge}` : null;
    return ages === null ? c.name : `${c.name} (${ages})`;
  };
  const byCategory = (amounts: Record<string, number>) => price.categories
    .filter((c) => amounts[c.id] !== undefined)
    .map((c) => amounts[c.id] === 0 ? `${who(c)} free` : `${money(amounts[c.id])} per ${who(c)}`)
    .join(", ");
  const date = (ms: number) =>
    new Intl.DateTimeFormat("en-US", {month: "short", day: "numeric", timeZone}).format(new Date(ms));
  const p = price.prices;
  return [
    byCategory(p.byCategory),
    p.uncategorised !== null && p.uncategorised > 0 ? `${money(p.uncategorised)} for anyone else` : "",
    p.perGroup !== null && p.perGroup > 0 ? `${money(p.perGroup)} per ${group}` : "",
    p.groupCap !== null ? `at most ${money(p.groupCap)} per ${group}` : "",
    ...p.tiers.map((t) => `${t.label.en} until ${date(t.until)}: ${byCategory(t.byCategory)}`),
  ].filter(Boolean).join("; ");
}
