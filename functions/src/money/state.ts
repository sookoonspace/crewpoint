/**
 * A registration's money state (Spec #321 Req 2, 9, 10, 29a, 30, 41;
 * Technical Decision 2; #327), pure, and mirrored by
 * `lib/app/features/money/domain/money_state.dart`. Both run
 * `functions/test/fixtures/money_state_cases.json`, so change them together.
 *
 * The figures are kept on the registration's money document and moved only
 * with a ledger entry in the same transaction. Amounts are cents; `paid`,
 * `refunded` and `pending` are the fee's part only, the donation is apart.
 */

export const PAYMENT_STATUSES = [
  "unpaid", "pending", "partlyPaid", "paid", "refunded", "disputed", "noFee",
] as const;
export type PaymentStatus = typeof PAYMENT_STATUSES[number];

export interface MoneyFigures {
  /** The stored fee's total (0 with No fee). */
  fee: number;
  noFee: boolean;
  /** The fee's part of every payment received. */
  paid: number;
  /** The fee's part of every refund. */
  refunded: number;
  /** Zelle and check reports not yet confirmed. */
  pending: number;
  donationPledged: number;
  donationReceived: number;
  disputeOpen: boolean;
  cancelled: boolean;
  /**
   * The cancellation's refund request (Req 33c, #333): `none` when there
   * never was one, `open` until Finance refunds or dismisses it, then
   * `closed`. Counts only once the registration is cancelled.
   */
  refundRequest?: "none" | "open" | "closed";
  /** The open request's amount. */
  refundRequested?: number;
}

export interface MoneyState {
  /** Fee minus payments plus refunds; below 0 when overpaid. */
  balanceDue: number;
  /** The balance due plus the donation pledged and not yet received (Req 29a). */
  amountToPay: number;
  /** The balance due less what is pending: fees only (Money screen, summary). */
  outstanding: number;
  /** How much was paid over the fee; Finance decides (Req 9). */
  refundDue: number;
  status: PaymentStatus;
}

/**
 * How a payment splits (Req 30): the fee first, the donation last, and
 * anything over both counts toward the fee, so Refund due shows.
 */
export function allocatePayment(
  amount: number,
  {balanceDue, donationOwed}: {balanceDue: number; donationOwed: number}
): {feePart: number; donationPart: number} {
  const toFee = Math.min(amount, Math.max(0, balanceDue));
  const donationPart = Math.min(amount - toFee, Math.max(0, donationOwed));
  return {feePart: amount - donationPart, donationPart};
}

/**
 * "Add $X to help cover processing fees" (Req 28, #331; owner decision
 * Dec 11, 2026): what Stripe's US card rate (2.9% + 30c) takes from
 * [total] cents, so the event receives the whole total. A voluntary
 * donation line, never a fee: no fee depends on the payment method (L4).
 */
export function processingHelpFor(total: number): number {
  if (total <= 0) return 0;
  // The smallest gross whose 2.9% + 30c leaves at least the total, in whole cents.
  const gross = Math.floor(((total + 30) * 1000 + 970) / 971);
  return gross - total;
}

/**
 * The state of [f], with the status in the order of Req 2: No fee if
 * marked; Disputed while a dispute is open; Refunded when cancelled with
 * everything paid refunded; Paid at a balance of $0 or less; Pending when a
 * report waits and nothing is confirmed; Partly paid; else Unpaid. The
 * donation never changes the status. A cancelled group owes nothing more,
 * is Paid while it keeps money, and its Refund due follows its refund
 * request (#333).
 */
export function moneyState(f: MoneyFigures): MoneyState {
  const net = f.paid - f.refunded;
  if (f.cancelled) {
    // A cancelled group owes nothing more (#333). What comes back is the
    // open request, nothing once it was refunded or dismissed, and without
    // any request (money arriving later) everything paid.
    const request = f.refundRequest ?? "none";
    const refundDue = request === "closed" ? 0 :
      request === "open" ? Math.min(f.refundRequested ?? 0, net) : net;
    const status: PaymentStatus =
      f.noFee ? "noFee" :
        f.disputeOpen ? "disputed" :
          f.paid > 0 && net <= 0 ? "refunded" :
            net > 0 ? "paid" :
              f.pending > 0 ? "pending" :
                "unpaid";
    return {balanceDue: 0, amountToPay: 0, outstanding: 0, refundDue: Math.max(0, refundDue), status};
  }
  const balanceDue = f.fee - f.paid + f.refunded;
  const status: PaymentStatus =
    f.noFee ? "noFee" :
      f.disputeOpen ? "disputed" :
        balanceDue <= 0 ? "paid" :
          f.pending > 0 && net <= 0 ? "pending" :
            net > 0 ? "partlyPaid" :
              "unpaid";
  return {
    balanceDue,
    amountToPay: Math.max(0, balanceDue) + Math.max(0, f.donationPledged - f.donationReceived),
    outstanding: Math.max(0, balanceDue - f.pending),
    refundDue: Math.max(0, -balanceDue),
    status,
  };
}

/**
 * Whether unpaid-balance reminders go to this group (Req 10, 21, 23, 41):
 * only Unpaid or Partly paid, never No fee, paying at check-in, or while a
 * Zelle or check report is pending (`pending`, its fee part in cents).
 */
export function owesReminder(state: MoneyState, {atCheckIn, pending}: {atCheckIn: boolean; pending: number}): boolean {
  return !atCheckIn && pending <= 0 && (state.status === "unpaid" || state.status === "partlyPaid");
}

/**
 * What one registration adds to `moneyTally/current`: amounts (`paid` net
 * of refunds), and `statuses` counting groups by payment status.
 */
export interface TallyShare {
  billed: number; paid: number; pending: number; outstanding: number; refunded: number; refundDue: number;
  donationsPledged: number; donationsReceived: number;
  statuses: Partial<Record<PaymentStatus, number>>;
}

export function tallyShare(f: MoneyFigures, s: MoneyState): TallyShare {
  return {
    billed: f.cancelled ? 0 : f.fee, paid: f.paid - f.refunded, pending: f.pending, outstanding: s.outstanding,
    refunded: f.refunded, refundDue: s.refundDue,
    donationsPledged: f.donationPledged, donationsReceived: f.donationReceived,
    statuses: {[s.status]: 1},
  };
}
