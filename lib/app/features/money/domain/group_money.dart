import 'package:flutter/foundation.dart';

import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';

/// A group's money as Finance sees it on the registration page (Spec #321
/// Req 2, 9, 10, 46, 48; #327), from `getGroupRegistration`'s `money`,
/// which only money.read receives. Amounts are cents.

DateTime? _time(Object? v) => v is num
    ? DateTime.fromMillisecondsSinceEpoch(v.toInt(), isUtc: true)
    : null;

int _int(Object? v) => v is num ? v.toInt() : 0;

/// One person's line in the fee.
@immutable
class FeeLineView {
  const FeeLineView({
    required this.personId,
    required this.name,
    required this.amount,
    this.categoryId,
    this.uncategorised = false,
  });

  final String personId;
  final String name;
  final int amount;
  final String? categoryId;

  /// Priced at the default price, as no age group fitted.
  final bool uncategorised;
}

/// One add-on, outside the cap.
@immutable
class FeeAddOnView {
  const FeeAddOnView({
    required this.sessionId,
    required this.name,
    required this.amount,
  });

  final String sessionId;

  /// The person's name.
  final String name;
  final int amount;
}

/// A change Finance made to the fee, with its reason.
@immutable
class FeeAdjustmentView {
  const FeeAdjustmentView({
    required this.amount,
    required this.reason,
    this.by = '',
    this.at,
  });

  final int amount;
  final String reason;

  /// Who made it, by name.
  final String by;
  final DateTime? at;
}

/// What a money history entry records.
enum MoneyEntryKind {
  payment,
  refund,
  refundReversed,
  adjustment,
  transfer,
  disputeOpened,
  disputeWon,
  disputeLost;

  static MoneyEntryKind? tryParse(Object? raw) {
    for (final k in values) {
      if (k.name == raw) return k;
    }
    return null;
  }
}

/// One ledger entry, newest first on the page.
@immutable
class MoneyHistoryEntry {
  const MoneyHistoryEntry({
    required this.id,
    required this.kind,
    required this.amount,
    this.method,
    this.reference,
    this.reason,
    this.by = '',
    this.at,
    this.noFee,
    this.newPrices = false,
    this.receiptNumber,
  });

  final String id;
  final MoneyEntryKind kind;

  /// Cents; an adjustment's is the change in the fee.
  final int amount;

  /// `cash`, `check`, `zelle` or `card`.
  final String? method;
  final String? reference;
  final String? reason;
  final String by;
  final DateTime? at;

  /// For a No fee change: whether it was turned on.
  final bool? noFee;

  /// Whether this was "Apply new prices".
  final bool newPrices;

  /// A payment's or refund's receipt number (#332), or null.
  final String? receiptNumber;
}

@immutable
class GroupMoney {
  const GroupMoney({
    required this.registrationId,
    required this.currency,
    required this.total,
    required this.status,
    this.lines = const [],
    this.groupPrice = 0,
    this.capApplied = 0,
    this.addOns = const [],
    this.adjustments = const [],
    this.noFee = false,
    this.paid = 0,
    this.refunded = 0,
    this.pending = 0,
    this.donationPledged = 0,
    this.donationReceived = 0,
    this.balanceDue = 0,
    this.amountToPay = 0,
    this.outstanding = 0,
    this.refundDue = 0,
    this.history = const [],
    this.atNewPrices,
    this.reports = const [],
    this.refundRequest,
    this.cardRefundable = 0,
  });

  static GroupMoney? tryParse(Object? raw) {
    if (raw is! Map || raw['registrationId'] is! String) return null;
    final fee = raw['fee'] is Map
        ? raw['fee'] as Map
        : const <Object?, Object?>{};
    final donation = raw['donation'] is Map
        ? raw['donation'] as Map
        : const <Object?, Object?>{};
    return GroupMoney(
      registrationId: raw['registrationId'] as String,
      currency: raw['currency'] as String? ?? 'USD',
      total: _int(fee['total']),
      status: PaymentStatus.tryParse(raw['status']),
      lines: [
        for (final l in (fee['lines'] as List?) ?? const [])
          if (l is Map)
            FeeLineView(
              personId: l['personId'] as String? ?? '',
              name: l['name'] as String? ?? '',
              amount: _int(l['amount']),
              categoryId: l['categoryId'] as String?,
              uncategorised: l['uncategorised'] == true,
            ),
      ],
      groupPrice: _int(fee['groupPrice']),
      capApplied: _int(fee['capApplied']),
      addOns: [
        for (final a in (fee['addOns'] as List?) ?? const [])
          if (a is Map)
            FeeAddOnView(
              sessionId: a['sessionId'] as String? ?? '',
              name: a['name'] as String? ?? '',
              amount: _int(a['amount']),
            ),
      ],
      adjustments: [
        for (final a in (raw['adjustments'] as List?) ?? const [])
          if (a is Map)
            FeeAdjustmentView(
              amount: _int(a['amount']),
              reason: a['reason'] as String? ?? '',
              by: a['by'] as String? ?? '',
              at: _time(a['at']),
            ),
      ],
      noFee: raw['noFee'] == true,
      paid: _int(raw['paid']),
      refunded: _int(raw['refunded']),
      pending: _int(raw['pending']),
      donationPledged: _int(donation['pledged']),
      donationReceived: _int(donation['received']),
      balanceDue: _int(raw['balanceDue']),
      amountToPay: _int(raw['amountToPay']),
      outstanding: _int(raw['outstanding']),
      refundDue: _int(raw['refundDue']),
      history: [
        for (final e in (raw['history'] as List?) ?? const [])
          if (e is Map && MoneyEntryKind.tryParse(e['kind']) != null)
            MoneyHistoryEntry(
              id: e['id'] as String? ?? '',
              kind: MoneyEntryKind.tryParse(e['kind'])!,
              amount: _int(e['amount']),
              method: e['method'] as String?,
              reference: e['reference'] as String?,
              reason: e['reason'] as String?,
              by: e['by'] as String? ?? '',
              at: _time(e['at']),
              noFee: e['noFee'] as bool?,
              newPrices: e['newPrices'] == true,
              receiptNumber: e['receiptNumber'] as String?,
            ),
      ],
      atNewPrices: (raw['atNewPrices'] as num?)?.toInt(),
      reports: [
        for (final r in (raw['reports'] as List?) ?? const [])
          ?PaymentReport.tryParse(r),
      ],
      refundRequest: RefundRequest.tryParse(raw['refundRequest']),
      cardRefundable: _int(raw['cardRefundable']),
    );
  }

  final String registrationId;
  final String currency;

  /// The fee after the group price, cap, add-ons and adjustments; 0 with
  /// No fee.
  final int total;

  /// Null while the group owes nothing yet (waitlisted, draft).
  final PaymentStatus? status;
  final List<FeeLineView> lines;
  final int groupPrice;

  /// How much the cap took off (0 when it did not apply).
  final int capApplied;
  final List<FeeAddOnView> addOns;
  final List<FeeAdjustmentView> adjustments;
  final bool noFee;
  final int paid;
  final int refunded;
  final int pending;
  final int donationPledged;
  final int donationReceived;
  final int balanceDue;
  final int amountToPay;
  final int outstanding;

  /// Paid over the fee; Finance decides what to do (Req 9).
  final int refundDue;
  final List<MoneyHistoryEntry> history;

  /// What "Apply new prices" would make the fee; null when it would not
  /// change.
  final int? atNewPrices;

  /// Zelle and check reports waiting for Finance (#328).
  final List<PaymentReport> reports;

  /// The cancellation's refund request (#333), open or closed.
  final RefundRequest? refundRequest;

  /// What is left of the card payments to refund to the card (#333).
  final int cardRefundable;

  /// The fee paid less refunds: the most a refund takes from the fee.
  int get feeRefundable => paid - refunded;

  /// Whether anything can be refunded at all.
  bool get refundable => feeRefundable > 0 || donationReceived > 0;

  /// The amount a new refund starts at: the open request, else Refund due.
  int get suggestedRefund =>
      refundRequest?.open ?? false ? refundRequest!.amount : refundDue;

  /// The fee before Finance's adjustments and No fee.
  int get priced =>
      lines.fold(0, (s, l) => s + l.amount) +
      groupPrice -
      capApplied +
      addOns.fold(0, (s, a) => s + a.amount);
}

/// The event's money line on the Registration summary (Req 64), from
/// `getRegistrationSummary`'s `money`, for money.read only.
@immutable
class RegistrationMoneyLine {
  const RegistrationMoneyLine({
    required this.currency,
    this.billed = 0,
    this.paid = 0,
    this.pending = 0,
    this.outstanding = 0,
    this.refundDue = 0,
  });

  static RegistrationMoneyLine? tryParse(Object? raw) => raw is Map
      ? RegistrationMoneyLine(
          currency: raw['currency'] as String? ?? 'USD',
          billed: _int(raw['billed']),
          paid: _int(raw['paid']),
          pending: _int(raw['pending']),
          outstanding: _int(raw['outstanding']),
          refundDue: _int(raw['refundDue']),
        )
      : null;

  final String currency;
  final int billed;

  /// Received less refunded.
  final int paid;
  final int pending;
  final int outstanding;
  final int refundDue;
}

/// One group on the Refund due list (Spec #321 Req 33c, 35; #333), from
/// `getRefundsDue`.
@immutable
class RefundDueRow {
  const RefundDueRow({
    required this.registrationId,
    required this.groupName,
    required this.refundDue,
    this.groupId,
    this.registrationStatus = '',
    this.cancelReason,
    this.feePaid = 0,
    this.donationReceived = 0,
    this.request,
  });

  static RefundDueRow? tryParse(Object? raw) {
    if (raw is! Map || raw['registrationId'] is! String) return null;
    return RefundDueRow(
      registrationId: raw['registrationId'] as String,
      groupId: raw['groupId'] as String?,
      groupName: raw['groupName'] as String? ?? '',
      registrationStatus: raw['registrationStatus'] as String? ?? '',
      cancelReason: raw['cancelReason'] as String?,
      refundDue: _int(raw['refundDue']),
      feePaid: _int(raw['feePaid']),
      donationReceived: _int(raw['donationReceived']),
      request: RefundRequest.tryParse(raw['request']),
    );
  }

  final String registrationId;
  final String? groupId;
  final String groupName;
  final String registrationStatus;

  /// `byGroup`, `byCommittee`, `eventCancelled` or `merged`, when cancelled.
  final String? cancelReason;
  final int refundDue;
  final int feePaid;
  final int donationReceived;
  final RefundRequest? request;

  bool get cancelled => registrationStatus == 'cancelled';
}

/// The Refund due list: every group owing a refund, and whether the event
/// was cancelled.
@immutable
class RefundsDue {
  const RefundsDue({
    required this.currency,
    this.total = 0,
    this.rows = const [],
    this.cancelledAt,
  });

  static RefundsDue tryParse(Object? raw) {
    final m = raw is Map ? raw : const <Object?, Object?>{};
    final cancelled = m['cancelled'] is Map ? m['cancelled'] as Map : null;
    return RefundsDue(
      currency: m['currency'] as String? ?? 'USD',
      total: _int(m['total']),
      rows: [
        for (final r in (m['rows'] as List?) ?? const [])
          ?RefundDueRow.tryParse(r),
      ],
      cancelledAt: cancelled == null ? null : _time(cancelled['at']),
    );
  }

  final String currency;
  final int total;
  final List<RefundDueRow> rows;

  /// When the Owner cancelled the event, or null.
  final DateTime? cancelledAt;
}
