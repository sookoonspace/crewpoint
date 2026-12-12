import 'package:flutter/foundation.dart';

import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';

/// Zelle and check reports, and a family's own money on My registration
/// (Spec #321 Req 20, 21, 45; L10, L32; #328). Amounts are cents.

DateTime? _time(Object? v) => v is num
    ? DateTime.fromMillisecondsSinceEpoch(v.toInt(), isUtc: true)
    : null;

int _int(Object? v) => v is num ? v.toInt() : 0;

/// How a family says they paid.
enum ReportMethod {
  zelle,
  check;

  static ReportMethod? tryParse(Object? raw) =>
      values.where((m) => m.name == raw).firstOrNull;
}

/// Where a report stands: Pending until Finance confirms or rejects it.
enum ReportStatus {
  pending,
  confirmed,
  rejected;

  static ReportStatus? tryParse(Object? raw) =>
      values.where((s) => s.name == raw).firstOrNull;
}

/// "I paid by Zelle" or "I'm mailing a check", as Finance and the family
/// see it (`paymentReports/{id}`).
@immutable
class PaymentReport {
  const PaymentReport({
    required this.id,
    required this.method,
    required this.amount,
    required this.sentOn,
    required this.status,
    this.senderName,
    this.checkNumber,
    this.reason,
    this.received,
    this.reportedAt,
  });

  static PaymentReport? tryParse(Object? raw) {
    if (raw is! Map || raw['id'] is! String) return null;
    final method = ReportMethod.tryParse(raw['method']);
    final status = ReportStatus.tryParse(raw['status']);
    if (method == null || status == null) return null;
    return PaymentReport(
      id: raw['id'] as String,
      method: method,
      amount: _int(raw['amount']),
      sentOn: raw['sentOn'] as String? ?? '',
      status: status,
      senderName: raw['senderName'] as String?,
      checkNumber: raw['checkNumber'] as String?,
      reason: raw['reason'] as String?,
      received: (raw['received'] as num?)?.toInt(),
      reportedAt: _time(raw['reportedAt']),
    );
  }

  final String id;
  final ReportMethod method;

  /// What the family said they sent.
  final int amount;

  /// The day they sent it, `YYYY-MM-DD`.
  final String sentOn;
  final ReportStatus status;
  final String? senderName;
  final String? checkNumber;

  /// Why Finance rejected it.
  final String? reason;

  /// What Finance received, once confirmed.
  final int? received;
  final DateTime? reportedAt;

  /// The day sent as a date, null when unreadable.
  DateTime? get sentDate => DateTime.tryParse(sentOn);
}

/// One person's line in the fee: "Amit (Adult) $150".
@immutable
class MyFeeLine {
  const MyFeeLine({required this.name, required this.amount, this.category});

  final String name;
  final int amount;

  /// The age group's name, when the person has one.
  final String? category;
}

/// A payment or refund on the family's record, from the ledger.
@immutable
class MyPayment {
  const MyPayment({
    required this.id,
    required this.refund,
    required this.amount,
    this.method,
    this.at,
    this.receiptNumber,
  });

  final String id;

  /// A refund (or a reversed one counts as a payment again).
  final bool refund;
  final int amount;

  /// `cash`, `check`, `zelle` or `card`.
  final String? method;
  final DateTime? at;

  /// Its numbered receipt (#332), downloadable through `getReceipt`; null
  /// for one recorded before receipts.
  final String? receiptNumber;
}

/// A family's own money (Req 45), from `getMyRegistration`'s `money`.
@immutable
class MyMoney {
  const MyMoney({
    required this.currency,
    required this.total,
    this.status,
    this.lines = const [],
    this.extras = 0,
    this.noFee = false,
    this.donationPledged = 0,
    this.donationReceived = 0,
    this.donationProcessingHelp = 0,
    this.donationBox = const DonationBox(),
    this.processingHelp = false,
    this.paid = 0,
    this.refunded = 0,
    this.pending = 0,
    this.balanceDue = 0,
    this.amountToPay = 0,
    this.refundDue = 0,
    this.payments = const [],
    this.reports = const [],
    this.methods = const [],
    this.zelleTo,
    this.zelleName,
    this.checkPayee,
    this.checkAddress,
    this.refundPolicy,
    this.cardOffered = false,
    this.partPayments = false,
    this.partMinimum = 0,
    this.checkout,
    this.cancelRefund,
    this.refundRequest,
  });

  static MyMoney? tryParse(Object? raw) {
    if (raw is! Map || raw['fee'] is! Map) return null;
    final fee = raw['fee'] as Map;
    final donation = raw['donation'] is Map
        ? raw['donation'] as Map
        : const <Object?, Object?>{};
    final ways = raw['ways'] is Map
        ? raw['ways'] as Map
        : const <Object?, Object?>{};
    final zelle = ways['zelle'] is Map ? ways['zelle'] as Map : null;
    final check = ways['check'] is Map ? ways['check'] as Map : null;
    final parts = ways['partPayments'] is Map
        ? ways['partPayments'] as Map
        : const <Object?, Object?>{};
    final page = raw['checkout'] is Map ? raw['checkout'] as Map : null;
    final lines = [
      for (final l in (fee['lines'] as List?) ?? const [])
        if (l is Map)
          MyFeeLine(
            name: l['name'] as String? ?? '',
            amount: _int(l['amount']),
            category: l['category'] as String?,
          ),
    ];
    final total = _int(fee['total']);
    return MyMoney(
      currency: raw['currency'] as String? ?? 'USD',
      total: total,
      status: PaymentStatus.tryParse(raw['status']),
      lines: lines,
      // The group price, add-ons, cap and adjustments together, so the
      // lines and this add up to the total.
      extras: total - lines.fold(0, (s, l) => s + l.amount),
      noFee: raw['noFee'] == true,
      donationPledged: _int(donation['pledged']),
      donationReceived: _int(donation['received']),
      donationProcessingHelp: _int(donation['processingHelp']),
      donationBox: DonationBox.tryParse(ways['donation']),
      processingHelp: ways['processingHelp'] == true,
      paid: _int(raw['paid']),
      refunded: _int(raw['refunded']),
      pending: _int(raw['pending']),
      balanceDue: _int(raw['balanceDue']),
      amountToPay: _int(raw['amountToPay']),
      refundDue: _int(raw['refundDue']),
      payments: [
        for (final p in (raw['payments'] as List?) ?? const [])
          if (p is Map && p['id'] is String)
            MyPayment(
              id: p['id'] as String,
              refund: p['kind'] == 'refund',
              amount: _int(p['amount']),
              method: p['method'] as String?,
              at: _time(p['at']),
              receiptNumber: p['receiptNumber'] as String?,
            ),
      ],
      reports: [
        for (final r in (raw['reports'] as List?) ?? const [])
          ?PaymentReport.tryParse(r),
      ],
      methods: [
        for (final m in (ways['methods'] as List?) ?? const [])
          ?MoneyMethod.tryParse(m),
      ],
      zelleTo: zelle?['to'] as String?,
      zelleName: zelle?['name'] as String?,
      checkPayee: check?['payee'] as String?,
      checkAddress: check?['address'] as String?,
      refundPolicy: RefundPolicy.tryParse(ways['refundPolicy']),
      cardOffered: raw['cardOffered'] == true,
      partPayments: parts['on'] == true,
      partMinimum: _int(parts['minimum']),
      checkout: page == null
          ? null
          : OpenCheckout(
              amount: _int(page['amount']),
              openedAt:
                  _time(page['openedAt']) ??
                  DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
            ),
      cancelRefund: (raw['cancelRefund'] as num?)?.toInt(),
      refundRequest: RefundRequest.tryParse(raw['refundRequest']),
    );
  }

  final String currency;

  /// The fee to pay; 0 with No fee.
  final int total;
  final PaymentStatus? status;
  final List<MyFeeLine> lines;

  /// What the fee adds beyond the people's lines (group price, add-ons,
  /// cap, adjustments), as one figure; 0 when nothing.
  final int extras;
  final bool noFee;
  final int donationPledged;
  final int donationReceived;

  /// The part of [donationPledged] that is help with processing fees
  /// (Req 28, #331).
  final int donationProcessingHelp;

  /// The event's donation box, for changing the donation (Req 29b).
  final DonationBox donationBox;

  /// The event offers help with processing fees.
  final bool processingHelp;
  final int paid;
  final int refunded;

  /// Reported and not yet confirmed; never counted as paid.
  final int pending;
  final int balanceDue;
  final int amountToPay;
  final int refundDue;
  final List<MyPayment> payments;

  /// Pending and rejected reports; confirmed ones are [payments].
  final List<PaymentReport> reports;
  final List<MoneyMethod> methods;
  final String? zelleTo;
  final String? zelleName;
  final String? checkPayee;
  final String? checkAddress;
  final RefundPolicy? refundPolicy;

  /// Whether the event offers card at all (Req 16a), even while its Stripe
  /// account is not Ready.
  final bool cardOffered;

  /// Whether "Pay another amount" is offered, and its minimum in cents.
  final bool partPayments;
  final int partMinimum;

  /// The card payment page open now, shown as "Payment processing…".
  final OpenCheckout? checkout;

  /// What cancelling now asks back under the refund policy (#333); null
  /// when no fee money was paid.
  final int? cancelRefund;

  /// The cancellation's refund request, once made (Req 33c).
  final RefundRequest? refundRequest;

  /// Card can be used now: offered and the Stripe account Ready.
  bool get cardReady => methods.contains(MoneyMethod.card);

  bool get offersZelle => methods.contains(MoneyMethod.zelle);
  bool get offersCheck => methods.contains(MoneyMethod.check);

  /// The fee with the donation pledged.
  int get grandTotal => total + donationPledged;

  /// The donation pledged and not yet received (Req 29a).
  int get donationOwed => donationPledged - donationReceived;

  /// The donation without help with processing fees.
  int get donationChosen => donationPledged - donationProcessingHelp;

  /// "Donation not yet sent: $N" shows: the fee is paid, a pledge is not.
  bool get donationNotSent => balanceDue <= 0 && donationOwed > 0;

  /// Help with processing fees can be added: switched on, cards taken.
  bool get processingHelpOffered => processingHelp && cardReady;
}

/// Who suggested a refund request's amount: the refund policy (a family's
/// own cancellation) or a full refund (the committee or a cancelled event).
enum RefundSuggestion { policy, full }

/// Where a refund request stands: open until Finance refunds or dismisses it.
enum RefundRequestStatus {
  open,
  refunded,
  dismissed;

  static RefundRequestStatus parse(Object? raw) =>
      values.where((s) => s.name == raw).firstOrNull ?? open;
}

/// A cancellation's refund request (Spec #321 Req 32, 33c; #333), as the
/// family and Finance see it. Amounts are cents.
@immutable
class RefundRequest {
  const RefundRequest({
    required this.amount,
    this.suggested = RefundSuggestion.policy,
    this.percent = 100,
    this.at,
    this.status = RefundRequestStatus.open,
    this.reason,
  });

  static RefundRequest? tryParse(Object? raw) {
    if (raw is! Map) return null;
    return RefundRequest(
      amount: _int(raw['amount']),
      suggested: raw['suggested'] == 'full'
          ? RefundSuggestion.full
          : RefundSuggestion.policy,
      percent: _int(raw['percent']),
      at: _time(raw['at']),
      status: RefundRequestStatus.parse(raw['status']),
      reason: raw['reason'] as String?,
    );
  }

  final int amount;
  final RefundSuggestion suggested;

  /// The policy's percent on the day (100 for a full refund).
  final int percent;
  final DateTime? at;
  final RefundRequestStatus status;

  /// Why Finance dismissed it.
  final String? reason;

  bool get open => status == RefundRequestStatus.open;
}

/// A card payment page open and not yet paid or expired (Req 16).
@immutable
class OpenCheckout {
  const OpenCheckout({required this.amount, required this.openedAt});

  final int amount;
  final DateTime openedAt;
}

/// After this long, "Payment processing…" adds that the card company has
/// not confirmed yet (Req 16a).
const stillWaitingAfter = Duration(minutes: 5);

/// Why "Pay another amount" cannot be paid (Req 17), checked as the server
/// does: not an amount above $0, more than [amountToPay], or below
/// [minimum] when it is not the whole remainder.
enum PayAmountProblem { invalid, tooMuch, belowMinimum }

PayAmountProblem? payAmountProblem({
  required String amountText,
  required int amountToPay,
  required int minimum,
}) {
  final amount = parseAmount(amountText);
  if (amount == null || amount <= 0) return PayAmountProblem.invalid;
  if (amount > amountToPay) return PayAmountProblem.tooMuch;
  if (amount < amountToPay && amount < minimum) {
    return PayAmountProblem.belowMinimum;
  }
  return null;
}

/// What is wrong with a report before it is sent (Req 16a), checked on
/// the device as the server does: an amount of $0 or less or above 10
/// times [amountToPay], a date after [today], a check without a number.
enum ReportProblem { amount, tooMuch, date, checkNumber }

Set<ReportProblem> reportProblems({
  required ReportMethod method,
  required String amountText,
  required DateTime? sentOn,
  required String checkNumber,
  required int amountToPay,
  required DateTime today,
}) {
  final amount = parseAmount(amountText);
  final day = DateTime(today.year, today.month, today.day);
  return {
    if (amount == null || amount <= 0)
      ReportProblem.amount
    else if (amount > 10 * amountToPay)
      ReportProblem.tooMuch,
    if (sentOn == null ||
        DateTime(sentOn.year, sentOn.month, sentOn.day).isAfter(day))
      ReportProblem.date,
    if (method == ReportMethod.check && checkNumber.trim().isEmpty)
      ReportProblem.checkNumber,
  };
}

/// A date as the server takes it, `YYYY-MM-DD`.
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
