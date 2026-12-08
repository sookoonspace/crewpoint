import 'package:flutter/foundation.dart';
import 'package:crewpoint_app/app/features/money/domain/money_format.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';

/// The prices an event page shows (Spec #321 Req 12), as `getEventPage`
/// sends them: never a payment detail or anyone's money.
@immutable
class PublicPrice {
  const PublicPrice({
    required this.currency,
    required this.prices,
    this.categories = const [],
  });

  static PublicPrice? tryParse(Object? raw) {
    if (raw is! Map) return null;
    return PublicPrice(
      currency: raw['currency'] as String? ?? 'USD',
      prices: MoneySettings.fromMaps({'prices': raw['prices']}, null),
      categories: [
        for (final c in (raw['categories'] as List?) ?? const [])
          ?EventCategory.tryParse(c),
      ],
    );
  }

  final String currency;
  final MoneySettings prices;
  final List<EventCategory> categories;
}

/// The words a price summary is made of, in the reader's language.
abstract interface class PriceSummaryWords {
  /// "$150 per Adult (18+)".
  String per(String amount, String who);

  /// "Child (up to 17) free".
  String free(String who);

  /// "18+".
  String agesFrom(int min);

  /// "up to 17".
  String agesUpTo(int max);

  /// "5–17".
  String agesBetween(int min, int max);

  /// "$100 for anyone else".
  String anyoneElse(String amount);

  /// "$25 per family".
  String perGroup(String amount, String group);

  /// "at most $600 per family".
  String cap(String amount, String group);

  /// "Early-bird until Mar 1: $125 per Adult (18+)".
  String tier(String label, String date, String prices);
}

/// A short price summary (Req 12), for example "$150 per Adult (18+),
/// Child (up to 17) free; Early-bird until Mar 1: $125 per Adult (18+)".
/// [group] is the event's word for a group, lower case; [date] formats a
/// tier's last day in the event's zone; [tierLabel] picks a tier's name in
/// the reader's language. Never shows how many have paid.
String priceSummary(
  PublicPrice price,
  PriceSummaryWords w, {
  required String group,
  required String Function(DateTime) date,
  String Function(PriceTier)? tierLabel,
}) {
  String money(int cents) => formatMoney(cents, price.currency);
  String who(EventCategory c) {
    final min = c.minAge;
    final max = c.maxAge;
    final ages = min != null && max != null
        ? w.agesBetween(min, max)
        : min != null
        ? w.agesFrom(min)
        : max != null
        ? w.agesUpTo(max)
        : null;
    return ages == null ? c.name : '${c.name} ($ages)';
  }

  String byCategory(Map<String, int> amounts) => [
    for (final c in price.categories)
      if (amounts[c.id] case final cents?)
        cents == 0 ? w.free(who(c)) : w.per(money(cents), who(c)),
  ].join(', ');

  final p = price.prices;
  final parts = [
    byCategory(p.byCategory),
    if (p.uncategorised case final cents? when cents > 0)
      w.anyoneElse(money(cents)),
    if (p.perGroup case final cents? when cents > 0)
      w.perGroup(money(cents), group),
    if (p.groupCap case final cents?) w.cap(money(cents), group),
    for (final t in p.tiers)
      w.tier(
        tierLabel?.call(t) ?? t.label.en,
        date(t.until),
        byCategory(t.byCategory),
      ),
  ].where((part) => part.isNotEmpty);
  return parts.join('; ');
}
