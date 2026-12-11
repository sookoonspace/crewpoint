import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';

/// An event's money settings (Spec #321 Req 1, 3, 15, 44; #325), kept in
/// `settings.money` and written only by `saveMoneySettings`. The server's
/// checks are `functions/src/money/settings.ts`; this reads the same shape
/// and flags the problems a form can show beside its fields.
///
/// Amounts are whole cents in the event's currency.

/// The ways to pay, in the order families see them (Req 15).
enum MoneyMethod {
  card,
  zelle,
  check,
  cash,
  atCheckIn;

  static MoneyMethod? tryParse(Object? raw) =>
      values.where((m) => m.name == raw).firstOrNull;
}

/// Currencies money can be set in (Req 3): among those the app offers, the
/// ones with two decimal places that Stripe takes.
const moneyCurrencies = ['USD', 'EUR', 'GBP', 'CAD', 'AUD', 'INR'];

/// Whether an event in [currency] may have prices; none means USD.
bool moneyCurrencySupported(String? currency) =>
    moneyCurrencies.contains(currency ?? 'USD');

/// The highest single amount, $100,000.
const maxAmount = 10000000;

/// Reads an amount typed as "150", "150.5", "1,500.00" or "$25" into
/// cents; null when it is not one.
int? parseAmount(String text) {
  final t = text.trim().replaceAll(',', '').replaceAll(r'$', '');
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(t);
  if (match == null) return null;
  final whole = int.parse(match[1]!);
  final cents = int.parse((match[2] ?? '0').padRight(2, '0'));
  final total = whole * 100 + cents;
  return total > maxAmount ? null : total;
}

/// Cents as a field shows them: "150", or "150.50" with cents.
String amountText(int cents) {
  final whole = cents ~/ 100;
  final rest = cents % 100;
  return rest == 0 ? '$whole' : '$whole.${rest.toString().padLeft(2, '0')}';
}

DateTime? _time(Object? raw) => raw is num
    ? DateTime.fromMillisecondsSinceEpoch(raw.toInt(), isUtc: true)
    : null;

Map<String, int> _amounts(Object? raw) => {
  if (raw is Map)
    for (final e in raw.entries)
      if (e.key is String && e.value is num)
        e.key as String: (e.value as num).toInt(),
};

Map<Object?, Object?> _map(Object? raw) => raw is Map ? raw : const {};

/// Prices in a date tier, such as early-bird, replacing the usual ones for
/// people added on or before [until].
@immutable
class PriceTier {
  const PriceTier({
    required this.until,
    required this.label,
    this.byCategory = const {},
  });

  static PriceTier? tryParse(Object? raw) {
    final m = _map(raw);
    final until = _time(m['until']);
    final label = LocalText.tryParse(m['label']);
    if (until == null || label == null) return null;
    return PriceTier(
      until: until,
      label: label,
      byCategory: _amounts(m['byCategory']),
    );
  }

  final DateTime until;
  final LocalText label;
  final Map<String, int> byCategory;

  Map<String, Object?> toMap() => {
    'until': until.millisecondsSinceEpoch,
    'label': label.toMap(),
    'byCategory': byCategory,
  };
}

/// One step of a refund policy: [percent] of the fee back until [until].
@immutable
class RefundStep {
  const RefundStep({required this.until, required this.percent});

  final DateTime until;
  final int percent;

  Map<String, Object?> toMap() => {
    'until': until.millisecondsSinceEpoch,
    'percent': percent,
  };
}

/// Dated percentages of the fee refunded on cancelling (Req 31).
@immutable
class RefundPolicy {
  const RefundPolicy({
    this.steps = const [],
    this.afterPercent = 0,
    this.keepCardFee = false,
  });

  static RefundPolicy? tryParse(Object? raw) {
    if (raw is! Map) return null;
    return RefundPolicy(
      steps: [
        for (final s in (raw['steps'] as List?) ?? const [])
          if (_time(_map(s)['until']) case final until?)
            RefundStep(
              until: until,
              percent: (_map(s)['percent'] as num?)?.toInt() ?? 0,
            ),
      ],
      afterPercent: (raw['afterPercent'] as num?)?.toInt() ?? 0,
      keepCardFee: raw['keepCardFee'] == true,
    );
  }

  final List<RefundStep> steps;
  final int afterPercent;
  final bool keepCardFee;

  Map<String, Object?> toMap() => {
    'steps': [for (final s in steps) s.toMap()],
    'afterPercent': afterPercent,
    'keepCardFee': keepCardFee,
  };
}

/// What a problem in the settings is about, so a form shows it beside the
/// right field. The server checks again and has the last word.
enum MoneyProblem {
  zelleDetails,
  checkDetails,
  partMinimum,
  donationHeading,
  tierName,
  tierOrder,
  refundOrder,
  refundPercent,
  ein,
  prefix,
  charityDetails,
}

/// An event's money settings; see the library comment.
@immutable
class MoneySettings {
  const MoneySettings({
    this.byCategory = const {},
    this.uncategorised,
    this.perGroup,
    this.groupCap,
    this.tiers = const [],
    this.addOns = const {},
    this.methods = const {},
    this.zelleTo = '',
    this.zelleName = '',
    this.checkPayee = '',
    this.checkAddress = '',
    this.processingHelp = false,
    this.paymentToConfirm = false,
    this.payBy,
    this.partPayments = false,
    this.partMinimum = 0,
    this.donation = false,
    this.donationHeading,
    this.donationNote,
    this.suggested = const [],
    this.refundPolicy,
    this.legalName = '',
    this.address = '',
    this.ein = '',
    this.charity501c3 = false,
    this.prefix = '',
  });

  /// The event's stored settings, with ways to pay it has not chosen taken
  /// from its template's `settings.money` ([template]), as the server's
  /// `withMoneyDefaults` does.
  factory MoneySettings.fromMaps(Object? stored, Object? template) {
    final s = _map(stored);
    final prices = _map(s['prices']);
    final storedMethods = _map(s['methods']);
    final templateMethods = _map(_map(template)['methods']);
    final zelle = _map(storedMethods['zelle']);
    final check = _map(storedMethods['check']);
    final part = _map(s['partPayments']);
    final donation = _map(s['donation']);
    final receipt = _map(s['receipt']);
    String text(Object? raw) => raw is String ? raw : '';
    int? amount(Object? raw) => raw is num ? raw.toInt() : null;
    return MoneySettings(
      byCategory: _amounts(prices['byCategory']),
      uncategorised: amount(prices['uncategorised']),
      perGroup: amount(prices['perGroup']),
      groupCap: amount(prices['groupCap']),
      tiers: [
        for (final t in (prices['tiers'] as List?) ?? const [])
          ?PriceTier.tryParse(t),
      ],
      addOns: _amounts(prices['addOns']),
      methods: {
        for (final m in MoneyMethod.values)
          if (storedMethods.containsKey(m.name)
              ? _map(storedMethods[m.name])['on'] == true
              : templateMethods[m.name] == true)
            m,
      },
      zelleTo: text(zelle['to']),
      zelleName: text(zelle['name']),
      checkPayee: text(check['payee']),
      checkAddress: text(check['address']),
      processingHelp: s['processingHelp'] == true,
      paymentToConfirm: s['paymentToConfirm'] == true,
      payBy: _time(s['payBy']),
      partPayments: part['on'] == true,
      partMinimum: amount(part['minimum']) ?? 0,
      donation: donation['on'] == true,
      donationHeading: LocalText.tryParse(donation['heading']),
      donationNote: LocalText.tryParse(donation['note']),
      suggested: [
        for (final a in (donation['suggested'] as List?) ?? const [])
          if (a is num) a.toInt(),
      ],
      refundPolicy: RefundPolicy.tryParse(s['refundPolicy']),
      legalName: text(receipt['legalName']),
      address: text(receipt['address']),
      ein: text(receipt['ein']),
      charity501c3: receipt['charity501c3'] == true,
      prefix: text(receipt['prefix']),
    );
  }

  final Map<String, int> byCategory;
  final int? uncategorised;
  final int? perGroup;
  final int? groupCap;
  final List<PriceTier> tiers;

  /// A price per person by sign-up session ID, outside the cap.
  final Map<String, int> addOns;

  /// The ways to pay that are on.
  final Set<MoneyMethod> methods;
  final String zelleTo;
  final String zelleName;
  final String checkPayee;
  final String checkAddress;
  final bool processingHelp;
  final bool paymentToConfirm;
  final DateTime? payBy;
  final bool partPayments;
  final int partMinimum;
  final bool donation;
  final LocalText? donationHeading;
  final LocalText? donationNote;
  final List<int> suggested;
  final RefundPolicy? refundPolicy;
  final String legalName;
  final String address;
  final String ein;
  final bool charity501c3;
  final String prefix;

  /// Whether any price is set, a $0 one included (Req 3).
  bool get hasPrices =>
      byCategory.isNotEmpty ||
      uncategorised != null ||
      perGroup != null ||
      tiers.isNotEmpty ||
      addOns.isNotEmpty;

  bool has(MoneyMethod m) => methods.contains(m);

  /// What `saveMoneySettings` takes.
  Map<String, Object?> toMap() => {
    'prices': {
      'byCategory': byCategory,
      'uncategorised': uncategorised,
      'perGroup': perGroup,
      'groupCap': groupCap,
      'tiers': [for (final t in tiers) t.toMap()],
      'addOns': addOns,
    },
    'methods': {
      'card': {'on': has(MoneyMethod.card)},
      'zelle': {
        'on': has(MoneyMethod.zelle),
        'to': zelleTo.trim(),
        'name': zelleName.trim(),
      },
      'check': {
        'on': has(MoneyMethod.check),
        'payee': checkPayee.trim(),
        'address': checkAddress.trim(),
      },
      'cash': {'on': has(MoneyMethod.cash)},
      'atCheckIn': {'on': has(MoneyMethod.atCheckIn)},
    },
    'processingHelp': processingHelp,
    'paymentToConfirm': paymentToConfirm,
    'payBy': payBy?.millisecondsSinceEpoch,
    'partPayments': {'on': partPayments, 'minimum': partMinimum},
    'donation': {
      'on': donation,
      'heading': donationHeading?.toMap(),
      'note': donationNote?.toMap(),
      'suggested': ([...suggested.toSet()]..sort()),
    },
    'refundPolicy': refundPolicy?.toMap(),
    'receipt': {
      'legalName': legalName.trim(),
      'address': address.trim(),
      'ein': ein.trim(),
      'charity501c3': charity501c3,
      'prefix': prefix.trim().toUpperCase(),
    },
  };

  /// What the form should flag before saving.
  Set<MoneyProblem> get problems {
    bool ascending(List<DateTime> dates) {
      for (var i = 1; i < dates.length; i++) {
        if (!dates[i].isAfter(dates[i - 1])) return false;
      }
      return true;
    }

    final policy = refundPolicy;
    return {
      if (has(MoneyMethod.zelle) &&
          (zelleTo.trim().isEmpty || zelleName.trim().isEmpty))
        MoneyProblem.zelleDetails,
      if (has(MoneyMethod.check) &&
          (checkPayee.trim().isEmpty || checkAddress.trim().isEmpty))
        MoneyProblem.checkDetails,
      if (partPayments && partMinimum < 1) MoneyProblem.partMinimum,
      if (donation && donationHeading == null) MoneyProblem.donationHeading,
      if (tiers.any((t) => t.label.en.trim().isEmpty)) MoneyProblem.tierName,
      if (!ascending([for (final t in tiers) t.until])) MoneyProblem.tierOrder,
      if (policy != null && !ascending([for (final s in policy.steps) s.until]))
        MoneyProblem.refundOrder,
      if (policy != null &&
          [
            policy.afterPercent,
            for (final s in policy.steps) s.percent,
          ].any((p) => p < 0 || p > 100))
        MoneyProblem.refundPercent,
      if (ein.trim().isNotEmpty &&
          !RegExp(r'^\d{2}-\d{7}$').hasMatch(ein.trim()))
        MoneyProblem.ein,
      if (prefix.trim().isNotEmpty &&
          !RegExp(
            r'^[A-Z0-9][A-Z0-9-]{0,19}$',
          ).hasMatch(prefix.trim().toUpperCase()))
        MoneyProblem.prefix,
      if (charity501c3 && (legalName.trim().isEmpty || ein.trim().isEmpty))
        MoneyProblem.charityDetails,
    };
  }

  /// The settings as JSON with keys sorted, so key order never makes two
  /// equal settings differ.
  String get _canonical => jsonEncode(_sorted(toMap()));

  static Object? _sorted(Object? v) => switch (v) {
    final Map<Object?, Object?> m => {
      for (final k in [...m.keys.map((k) => '$k')]..sort()) k: _sorted(m[k]),
    },
    final List<Object?> l => [for (final x in l) _sorted(x)],
    _ => v,
  };

  @override
  bool operator ==(Object other) =>
      other is MoneySettings && other._canonical == _canonical;

  @override
  int get hashCode => _canonical.hashCode;
}

/// The largest donation one form or change takes, in cents: $100,000, as
/// the server's `MAX_DONATION`.
const maxDonation = 10000000;

/// The event's donation box (Req 27): on, its heading and note in English
/// and Gujarati, and suggested amounts in cents.
@immutable
class DonationBox {
  const DonationBox({
    this.on = false,
    this.heading,
    this.note,
    this.suggested = const [],
  });

  static DonationBox tryParse(Object? raw) {
    if (raw is! Map) return const DonationBox();
    return DonationBox(
      on: raw['on'] == true,
      heading: LocalText.tryParse(raw['heading']),
      note: LocalText.tryParse(raw['note']),
      suggested: [
        for (final a in (raw['suggested'] as List?) ?? const [])
          if (a is num && a > 0) a.toInt(),
      ],
    );
  }

  final bool on;
  final LocalText? heading;
  final LocalText? note;
  final List<int> suggested;
}
