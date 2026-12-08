/**
 * A registration's stored fee (Spec #321 Req 8, 9, 11; Technical Decision
 * 1; #326), kept in `registrations/{id}/money/current` under `fee` and
 * written only by the server. Pure apart from [moneyDoc].
 *
 * When a group's people change, people already priced keep their line
 * unless their category changed (then they are priced again on their own
 * pricing date), new people are priced at that day's rules, add-ons already
 * chosen keep their price, and the group price and cap keep the rules of
 * the first pricing, so later price changes never change a stored fee.
 */
import {Fee, FeeAddOn, FeeAdjustment, FeeLine, feeFrom, priceGroup} from "./pricing";
import {MoneyPrices} from "./settings";

export interface StoredFee extends Fee {
  /** When the fee was last worked out, in milliseconds. */
  pricedAt: number;
  /** The group price and cap in force at the first pricing. */
  rules: {perGroup: number | null; groupCap: number | null};
}

export interface FeePerson {
  id: string;
  categoryId: string | null;
  /** Sign-up session IDs. */
  addOns: string[];
}

/** Works a group's fee out again; see the module comment. */
export function repriceGroup({prices, people, stored, now, adjustments = [], noFee = false}: {
  prices: MoneyPrices;
  people: FeePerson[];
  stored: StoredFee | null;
  now: number;
  adjustments?: FeeAdjustment[];
  noFee?: boolean;
}): StoredFee {
  const rules = stored?.rules ?? {perGroup: prices.perGroup, groupCap: prices.groupCap};
  const storedLine = new Map((stored?.lines ?? []).map((l) => [l.personId, l]));
  const fresh = priceGroup({
    prices,
    people: people.map((p) => ({...p, addOns: [], pricedOn: storedLine.get(p.id)?.pricedOn ?? now})),
    adjustments: [],
    noFee: false,
  });
  const lines: FeeLine[] = fresh.lines.map((line) => {
    const kept = storedLine.get(line.personId);
    return kept && kept.categoryId === line.categoryId ? kept : line;
  });
  const storedAddOn = new Map((stored?.addOns ?? []).map((a) => [`${a.personId}/${a.sessionId}`, a.amount]));
  const addOns: FeeAddOn[] = people.flatMap((p) => p.addOns.flatMap((sessionId) => {
    const amount = storedAddOn.get(`${p.id}/${sessionId}`) ?? prices.addOns[sessionId];
    return amount === undefined ? [] : [{personId: p.id, sessionId, amount}];
  }));
  const fee = feeFrom({
    lines,
    groupPrice: people.length > 0 ? rules.perGroup ?? 0 : 0,
    groupCap: rules.groupCap,
    addOns,
    adjustments,
    noFee,
  });
  return {...fee, pricedAt: now, rules};
}

/** A stored fee as read from Firestore, or null. */
export function storedFeeOf(data: FirebaseFirestore.DocumentData | undefined): StoredFee | null {
  const fee = data?.fee;
  return fee && Array.isArray(fee.lines) && fee.rules ? fee as StoredFee : null;
}

/** Where a registration's money lives (read only with money.read). */
export function moneyDoc(registration: FirebaseFirestore.DocumentReference): FirebaseFirestore.DocumentReference {
  return registration.collection("money").doc("current");
}

/**
 * The fee to store for a group, or null when the event has no prices and
 * the group was never priced (Req 11). [money] is the registration's money
 * document, holding the stored fee and Finance's `noFee` and `adjustments`
 * (#327).
 */
export function feeToStore({prices, priced, people, money, now}: {
  prices: MoneyPrices;
  /** Whether the event has prices (`hasPrices`). */
  priced: boolean;
  people: FeePerson[];
  money: FirebaseFirestore.DocumentData | undefined;
  now: number;
}): StoredFee | null {
  const stored = storedFeeOf(money);
  if (!priced && !stored) return null;
  const adjustments: FeeAdjustment[] = Array.isArray(money?.adjustments) ?
    money!.adjustments
      .filter((a: {amount?: unknown}) => typeof a?.amount === "number")
      .map((a: {amount: number; reason?: unknown}) => ({amount: a.amount, reason: String(a.reason ?? "")})) :
    [];
  return repriceGroup({prices, people, stored, now, adjustments, noFee: money?.noFee === true});
}
