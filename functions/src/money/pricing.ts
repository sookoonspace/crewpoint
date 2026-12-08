/**
 * A group's fee (Spec #321 Req 7, 7a, 9, 10; Technical Decision 2; #326),
 * pure, and mirrored by `lib/app/features/money/domain/pricing.dart`. Both
 * run `functions/test/fixtures/pricing_cases.json`, so change them together.
 *
 * In order: (1) each person's price for their category from the date tier
 * in force on their pricing date (the day they were added); someone with no
 * category pays the event's default price, else $0, and is flagged;
 * (2) the flat group price; (3) the cap on (1) and (2); (4) session add-ons,
 * which the cap never covers; (5) Finance's adjustments; (6) never below
 * $0. "No fee" keeps the lines and owes nothing. Amounts are cents.
 */
import {MoneyPrices, PriceTier} from "./settings";

export interface PricedPerson {
  id: string;
  /** Their category, worked out by age on the event's first day, or null. */
  categoryId: string | null;
  /** When they were added to the group, in milliseconds. */
  pricedOn: number;
  /** Sign-up session IDs they chose. */
  addOns: string[];
}

export interface FeeAdjustment {
  /** Cents, negative for a discount. */
  amount: number;
  reason: string;
}

export interface FeeLine {
  personId: string;
  categoryId: string | null;
  pricedOn: number;
  amount: number;
  /** The tier in force on [pricedOn] (its English name), or null. */
  tier: string | null;
  /** No category: priced at the default and flagged for Finance. */
  uncategorised: boolean;
}

export interface FeeAddOn {
  personId: string;
  sessionId: string;
  amount: number;
}

export interface Fee {
  lines: FeeLine[];
  groupPrice: number;
  /** How much the cap took off. */
  capApplied: number;
  addOns: FeeAddOn[];
  /** The sum of Finance's adjustments. */
  adjustments: number;
  total: number;
}

export interface PricingInput {
  prices: MoneyPrices;
  people: PricedPerson[];
  adjustments: FeeAdjustment[];
  noFee: boolean;
}

/** The earliest tier still open on [when], or null. */
export function tierOn(tiers: readonly PriceTier[], when: number): PriceTier | null {
  return [...tiers].sort((a, b) => a.until - b.until).find((t) => when <= t.until) ?? null;
}

/** Works out a group's fee; see the module comment. */
export function priceGroup({prices, people, adjustments, noFee}: PricingInput): Fee {
  const lines = people.map((p): FeeLine => {
    const tier = tierOn(prices.tiers, p.pricedOn);
    if (p.categoryId === null) {
      return {
        personId: p.id, categoryId: null, pricedOn: p.pricedOn,
        amount: prices.uncategorised ?? 0, tier: tier?.label.en ?? null, uncategorised: true,
      };
    }
    const amount = tier?.byCategory[p.categoryId] ?? prices.byCategory[p.categoryId] ?? 0;
    return {
      personId: p.id, categoryId: p.categoryId, pricedOn: p.pricedOn,
      amount, tier: tier?.label.en ?? null, uncategorised: false,
    };
  });
  const addOns = people.flatMap((p) => p.addOns
    .filter((sessionId) => prices.addOns[sessionId] !== undefined)
    .map((sessionId) => ({personId: p.id, sessionId, amount: prices.addOns[sessionId]})));
  return feeFrom({
    lines,
    groupPrice: people.length > 0 ? prices.perGroup ?? 0 : 0,
    groupCap: prices.groupCap,
    addOns,
    adjustments,
    noFee,
  });
}

/**
 * Steps (2) to (6) from priced lines and add-ons: the group price, the cap
 * on lines and group price, add-ons on top, adjustments, never below $0.
 */
export function feeFrom({lines, groupPrice, groupCap, addOns, adjustments, noFee}: {
  lines: FeeLine[];
  groupPrice: number;
  groupCap: number | null;
  addOns: FeeAddOn[];
  adjustments: FeeAdjustment[];
  noFee: boolean;
}): Fee {
  const subtotal = lines.reduce((sum, l) => sum + l.amount, 0) + groupPrice;
  const capApplied = groupCap !== null && subtotal > groupCap ? subtotal - groupCap : 0;
  const adjusted = adjustments.reduce((sum, a) => sum + a.amount, 0);
  const total = noFee ? 0 :
    Math.max(0, subtotal - capApplied + addOns.reduce((sum, a) => sum + a.amount, 0) + adjusted);
  return {lines, groupPrice, capApplied, addOns, adjustments: adjusted, total};
}
