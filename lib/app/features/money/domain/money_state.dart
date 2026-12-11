import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// A registration's money state (Spec #321 Req 2, 9, 10, 29a, 30, 41;
/// Technical Decision 2; #327), pure, mirroring
/// `functions/src/money/state.ts`. Both run
/// `functions/test/fixtures/money_state_cases.json`, so change them
/// together. Amounts are cents; `paid`, `refunded` and `pending` are the
/// fee's part only, the donation is apart.

/// The payment statuses of Req 2, by their server names.
enum PaymentStatus {
  unpaid,
  pending,
  partlyPaid,
  paid,
  refunded,
  disputed,
  noFee;

  static PaymentStatus? tryParse(Object? raw) {
    for (final s in values) {
      if (s.name == raw) return s;
    }
    return null;
  }
}

@immutable
class MoneyFigures {
  const MoneyFigures({
    required this.fee,
    this.noFee = false,
    this.paid = 0,
    this.refunded = 0,
    this.pending = 0,
    this.donationPledged = 0,
    this.donationReceived = 0,
    this.disputeOpen = false,
    this.cancelled = false,
  });

  final int fee;
  final bool noFee;
  final int paid;
  final int refunded;
  final int pending;
  final int donationPledged;
  final int donationReceived;
  final bool disputeOpen;
  final bool cancelled;
}

@immutable
class MoneyState {
  const MoneyState({
    required this.balanceDue,
    required this.amountToPay,
    required this.outstanding,
    required this.refundDue,
    required this.status,
  });

  /// Fee minus payments plus refunds; below 0 when overpaid.
  final int balanceDue;

  /// The balance due plus the donation pledged and not yet received.
  final int amountToPay;

  /// The balance due less what is pending: fees only.
  final int outstanding;

  /// How much was paid over the fee; Finance decides (Req 9).
  final int refundDue;
  final PaymentStatus status;
}

/// How a payment splits (Req 30): the fee first, the donation last, and
/// anything over both counts toward the fee, so Refund due shows.
({int feePart, int donationPart}) allocatePayment(
  int amount, {
  required int balanceDue,
  required int donationOwed,
}) {
  final toFee = math.min(amount, math.max(0, balanceDue));
  final donationPart = math.min(amount - toFee, math.max(0, donationOwed));
  return (feePart: amount - donationPart, donationPart: donationPart);
}

/// "Add $X to help cover processing fees" (Req 28, #331): what Stripe's US
/// card rate (2.9% + 30c) takes from [total] cents, so the event receives
/// the whole total; see `functions/src/money/state.ts`.
int processingHelpFor(int total) {
  if (total <= 0) return 0;
  // The smallest gross whose 2.9% + 30c leaves at least the total.
  final gross = ((total + 30) * 1000 + 970) ~/ 971;
  return gross - total;
}

/// The state of [f], with the status in the order of Req 2; see
/// `functions/src/money/state.ts`.
MoneyState moneyState(MoneyFigures f) {
  final balanceDue = f.fee - f.paid + f.refunded;
  final net = f.paid - f.refunded;
  final status = f.noFee
      ? PaymentStatus.noFee
      : f.disputeOpen
      ? PaymentStatus.disputed
      : f.cancelled && f.paid > 0 && net <= 0
      ? PaymentStatus.refunded
      : balanceDue <= 0
      ? PaymentStatus.paid
      : f.pending > 0 && net <= 0
      ? PaymentStatus.pending
      : net > 0
      ? PaymentStatus.partlyPaid
      : PaymentStatus.unpaid;
  return MoneyState(
    balanceDue: balanceDue,
    amountToPay:
        math.max(0, balanceDue) +
        math.max(0, f.donationPledged - f.donationReceived),
    outstanding: math.max(0, balanceDue - f.pending),
    refundDue: math.max(0, -balanceDue),
    status: status,
  );
}

/// Whether unpaid-balance reminders go to this group (Req 10, 21, 23, 41):
/// never while paying at check-in or while a report is [pending] (cents).
bool owesReminder(
  MoneyState state, {
  required bool atCheckIn,
  required int pending,
}) =>
    !atCheckIn &&
    pending <= 0 &&
    (state.status == PaymentStatus.unpaid ||
        state.status == PaymentStatus.partlyPaid);
