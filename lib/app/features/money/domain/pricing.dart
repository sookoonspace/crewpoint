import 'package:flutter/foundation.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';

/// A group's fee (Spec #321 Req 7, 7a, 9, 10; Technical Decision 2; #326),
/// pure, mirroring `functions/src/money/pricing.ts`. Both run
/// `functions/test/fixtures/pricing_cases.json`, so change them together.
/// The form shows it as "Fee so far"; the server's fee is the one that
/// counts.
///
/// In order: (1) each person's price for their category from the date tier
/// in force on their pricing date; someone with no category pays the
/// default price, else $0, and is flagged; (2) the flat group price; (3) the
/// cap on (1) and (2); (4) session add-ons, outside the cap; (5) Finance's
/// adjustments; (6) never below $0. "No fee" keeps the lines and owes
/// nothing. Amounts are cents.

@immutable
class PricedPerson {
  const PricedPerson({
    required this.id,
    required this.categoryId,
    required this.pricedOn,
    this.addOns = const [],
  });

  final String id;

  /// Worked out by age on the event's first day, or null.
  final String? categoryId;

  /// When they were added to the group.
  final DateTime pricedOn;

  /// Sign-up session IDs they chose.
  final List<String> addOns;
}

@immutable
class FeeAdjustment {
  const FeeAdjustment(this.amount, this.reason);

  /// Cents, negative for a discount.
  final int amount;
  final String reason;
}

@immutable
class FeeLine {
  const FeeLine({
    required this.personId,
    required this.categoryId,
    required this.pricedOn,
    required this.amount,
    required this.tier,
    required this.uncategorised,
  });

  final String personId;
  final String? categoryId;
  final DateTime pricedOn;
  final int amount;

  /// The tier in force on [pricedOn] (its English name), or null.
  final String? tier;

  /// No category: priced at the default and flagged for Finance.
  final bool uncategorised;

  Map<String, Object?> toMap() => {
    'personId': personId,
    'categoryId': categoryId,
    'pricedOn': pricedOn.millisecondsSinceEpoch,
    'amount': amount,
    'tier': tier,
    'uncategorised': uncategorised,
  };
}

@immutable
class FeeAddOn {
  const FeeAddOn(this.personId, this.sessionId, this.amount);

  final String personId;
  final String sessionId;
  final int amount;

  Map<String, Object?> toMap() => {
    'personId': personId,
    'sessionId': sessionId,
    'amount': amount,
  };
}

@immutable
class Fee {
  const Fee({
    this.lines = const [],
    this.groupPrice = 0,
    this.capApplied = 0,
    this.addOns = const [],
    this.adjustments = 0,
    this.total = 0,
  });

  final List<FeeLine> lines;
  final int groupPrice;

  /// How much the cap took off.
  final int capApplied;
  final List<FeeAddOn> addOns;

  /// The sum of Finance's adjustments.
  final int adjustments;
  final int total;

  /// The same shape as the server's fee, for comparing.
  Map<String, Object?> toMap() => {
    'lines': [for (final l in lines) l.toMap()],
    'groupPrice': groupPrice,
    'capApplied': capApplied,
    'addOns': [for (final a in addOns) a.toMap()],
    'adjustments': adjustments,
    'total': total,
  };
}

/// The earliest tier still open on [when], or null.
PriceTier? tierOn(List<PriceTier> tiers, DateTime when) {
  final sorted = [...tiers]..sort((a, b) => a.until.compareTo(b.until));
  return sorted.where((t) => !when.isAfter(t.until)).firstOrNull;
}

/// Works out a group's fee from the event's [prices]; see the library
/// comment.
Fee priceGroup(
  MoneySettings prices,
  List<PricedPerson> people, {
  List<FeeAdjustment> adjustments = const [],
  bool noFee = false,
}) {
  final lines = [
    for (final p in people)
      () {
        final tier = tierOn(prices.tiers, p.pricedOn);
        final category = p.categoryId;
        return FeeLine(
          personId: p.id,
          categoryId: category,
          pricedOn: p.pricedOn,
          amount: category == null
              ? prices.uncategorised ?? 0
              : tier?.byCategory[category] ?? prices.byCategory[category] ?? 0,
          tier: tier?.label.en,
          uncategorised: category == null,
        );
      }(),
  ];
  final groupPrice = people.isEmpty ? 0 : prices.perGroup ?? 0;
  final subtotal = lines.fold<int>(0, (sum, l) => sum + l.amount) + groupPrice;
  final cap = prices.groupCap;
  final capApplied = cap != null && subtotal > cap ? subtotal - cap : 0;
  final addOns = [
    for (final p in people)
      for (final sessionId in p.addOns)
        if (prices.addOns[sessionId] case final amount?)
          FeeAddOn(p.id, sessionId, amount),
  ];
  final adjusted = adjustments.fold<int>(0, (sum, a) => sum + a.amount);
  final owed =
      subtotal -
      capApplied +
      addOns.fold<int>(0, (sum, a) => sum + a.amount) +
      adjusted;
  final total = noFee || owed < 0 ? 0 : owed;
  return Fee(
    lines: lines,
    groupPrice: groupPrice,
    capApplied: capApplied,
    addOns: addOns,
    adjustments: adjusted,
    total: total,
  );
}
