// Spec #321 Req 7, 7a, 9, 10; Testing Strategy 1 (#326): the same fee cases
// as the server (functions/test/money/pricing.test.ts), so the form's
// "Fee so far" cannot drift from the fee the server stores.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/pricing.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';

void main() {
  final cases =
      (jsonDecode(
                File(
                  'functions/test/fixtures/pricing_cases.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>)['cases']
          as List<dynamic>;

  int ms(Object? iso) => DateTime.parse(iso! as String).millisecondsSinceEpoch;

  for (final raw in cases) {
    final c = raw as Map<String, dynamic>;
    test(c['name'] as String, () {
      final categories = [
        for (final x in (c['categories'] as List?) ?? const [])
          ?EventCategory.tryParse(x),
      ];
      final firstDay = c['firstDay'] == null
          ? null
          : DateTime.parse('${c['firstDay']}T00:00:00Z');
      final prices = c['prices'] as Map<String, dynamic>;
      final settings = MoneySettings.fromMaps({
        'prices': {
          ...prices,
          'tiers': [
            for (final t in (prices['tiers'] as List?) ?? const [])
              {...(t as Map<String, dynamic>), 'until': ms(t['until'])},
          ],
        },
      }, null);
      final people = [
        for (final p in (c['people'] as List).cast<Map<String, dynamic>>())
          PricedPerson(
            id: p['id'] as String,
            categoryId: p.containsKey('birthDate')
                ? categoryFor(
                    p['birthDate'] as String,
                    firstDay!,
                    categories,
                  )?.id
                : p['categoryId'] as String?,
            pricedOn: DateTime.fromMillisecondsSinceEpoch(
              ms(p['pricedOn']),
              isUtc: true,
            ),
            addOns: [...?(p['addOns'] as List?)?.cast<String>()],
          ),
      ];
      final fee = priceGroup(
        settings,
        people,
        adjustments: [
          for (final a in (c['adjustments'] as List?) ?? const [])
            FeeAdjustment(
              (a as Map<String, dynamic>)['amount'] as int,
              a['reason'] as String,
            ),
        ],
        noFee: c['noFee'] == true,
      );
      final expected = c['expected'] as Map<String, dynamic>;
      expect(fee.toMap(), {
        ...expected,
        'lines': [
          for (final l
              in (expected['lines'] as List).cast<Map<String, dynamic>>())
            {...l, 'pricedOn': ms(l['pricedOn'])},
        ],
      });
    });
  }
}
