/**
 * The refund a cancellation suggests (Spec #321 Req 31, 32, 33c; L15, L35;
 * #333), pure; cases in `functions/test/fixtures/refund_policy_cases.json`.
 *
 * A family's cancellation gets the policy's percent of the fee paid (net
 * of refunds) on the day it cancels: the first step whose `until` is not
 * past, else `afterPercent`. Without a policy everything paid comes back.
 * With `keepCardFee` the card fee on the fee's card payments is kept back
 * first. A committee cancellation suggests everything paid (L35).
 * Donations are never in it: Finance refunds one only by choice (L40).
 * Amounts are cents.
 */
import {RefundPolicy} from "./settings";

/**
 * What the card company keeps of a card payment of [amount] cents: Stripe's
 * US rate, 2.9% + 30c, as help with processing fees works it out (#331).
 */
export function cardFeeOf(amount: number): number {
  return amount > 0 ? Math.round(amount * 0.029) + 30 : 0;
}

/** The policy's percent on [at] (milliseconds); 100 without a policy. */
export function policyPercent(policy: RefundPolicy | null, at: number): number {
  if (!policy) return 100;
  const step = policy.steps.find((s) => at <= s.until);
  return step ? step.percent : policy.afterPercent;
}

export function suggestedRefund({policy, feePaid, cardFeeParts, at, by}: {
  policy: RefundPolicy | null;
  /** The fee's part of every payment less the fee's part of every refund. */
  feePaid: number;
  /** The fee part of each card payment. */
  cardFeeParts: number[];
  at: number;
  by: "group" | "committee";
}): number {
  const paid = Math.max(0, feePaid);
  if (by === "committee") return paid;
  const kept = policy?.keepCardFee ? cardFeeParts.reduce((s, p) => s + cardFeeOf(p), 0) : 0;
  return Math.round(Math.max(0, paid - kept) * policyPercent(policy, at) / 100);
}
