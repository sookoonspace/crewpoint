// Spec #321 Req 9, 13 (#326): the form's "Fee so far" when editing keeps
// the lines the server stored, as functions/test/money/fees.test.ts checks
// on the server.
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/pricing.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_form.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';

void main() {
  final feb = DateTime.utc(2027, 2, 10, 18);
  final may = DateTime.utc(2027, 5, 2, 18);
  const prices = MoneySettings(
    byCategory: {'adult': 15000, 'child': 5000},
    groupCap: 18000,
    addOns: {'golf': 2500},
  );

  test(
    'a stored fee read from the server keeps its lines, rules and add-ons',
    () {
      final stored = feeFromMap({
        'lines': [
          {
            'personId': 'a',
            'categoryId': 'adult',
            'pricedOn': feb.millisecondsSinceEpoch,
            'amount': 12500,
            'tier': 'Early-bird',
          },
          {
            'personId': 'c',
            'categoryId': 'child',
            'pricedOn': feb.millisecondsSinceEpoch,
            'amount': 5000,
          },
        ],
        'groupPrice': 0,
        'capApplied': 0,
        'addOns': [
          {'personId': 'a', 'sessionId': 'golf', 'amount': 2000},
        ],
        'adjustments': 0,
        'total': 19500,
        'rules': {'perGroup': null, 'groupCap': null},
      })!;
      final fee = repriceGroup(
        prices,
        [
          PricedPerson(
            id: 'a',
            categoryId: 'adult',
            pricedOn: may,
            addOns: const ['golf'],
          ),
          PricedPerson(id: 'c', categoryId: 'child', pricedOn: may),
          PricedPerson(id: 'n', categoryId: 'adult', pricedOn: may),
        ],
        now: may,
        stored: stored.fee,
        rules: stored.rules,
      );
      expect([for (final l in fee.lines) l.amount], [12500, 5000, 15000]);
      expect(fee.lines[0].pricedOn, feb);
      expect(fee.lines[2].pricedOn, may);
      // The first pricing had no cap, so today's cap does not apply.
      expect(fee.capApplied, 0);
      expect(fee.addOns.single.amount, 2000);
      expect(fee.total, 34500);
    },
  );

  test('a person whose age band changed is priced again', () {
    final stored = repriceGroup(prices, [
      PricedPerson(id: 'c', categoryId: 'child', pricedOn: feb),
    ], now: feb);
    final fee = repriceGroup(
      prices,
      [PricedPerson(id: 'c', categoryId: 'adult', pricedOn: may)],
      now: may,
      stored: stored,
    );
    expect(fee.lines.single.amount, 15000);
    expect(fee.lines.single.pricedOn, feb);
  });

  test(
    'feeSoFar prices the people as typed, by their age band on the first day',
    () {
      final spec = RegistrationFormSpec(
        slug: 's',
        title: 'Convention',
        timeZone: 'America/Chicago',
        startDate: DateTime.utc(2027, 7, 16),
        blocks: const {RegistrationBlock.people},
        categories: const [
          EventCategory(id: 'child', name: 'Child', maxAge: 17),
          EventCategory(id: 'adult', name: 'Adult', minAge: 18),
        ],
        money: const FormMoney(currency: 'USD', prices: prices),
      );
      const draft = RegistrationDraft(
        submissionId: 'x',
        people: [
          PersonEntry(name: 'Neel', birthDate: '2009-07-17'),
          PersonEntry(
            name: 'Rohan',
            birthDate: '2009-07-16',
            signUps: {'golf'},
          ),
        ],
      );
      final fee = spec.feeSoFar(draft, may)!;
      expect([for (final l in fee.lines) l.categoryId], ['child', 'adult']);
      expect(fee.total, 18000 + 2500);
      expect(
        const RegistrationFormSpec(
          slug: 's',
          title: 'x',
          timeZone: 'UTC',
        ).feeSoFar(draft, may),
        isNull,
      );
    },
  );

  test("the form reads the server's money and stored fee", () {
    final spec = RegistrationFormSpec.fromMap({
      'slug': 's',
      'title': 'Convention',
      'timeZone': 'America/Chicago',
      'money': {
        'currency': 'USD',
        'prices': const {
          'byCategory': {'adult': 15000},
        },
        'methods': const ['zelle', 'bitcoin', 'cash'],
        'payBy': DateTime.utc(2027, 6).millisecondsSinceEpoch,
      },
      'fee': const {
        'lines': [
          {'personId': 'a', 'categoryId': 'adult', 'pricedOn': 0, 'amount': 12500},
        ],
        'total': 12500,
        'rules': {'perGroup': 1000, 'groupCap': null},
      },
    });
    expect(spec.money!.prices.byCategory, {'adult': 15000});
    expect(spec.money!.methods, [MoneyMethod.zelle, MoneyMethod.cash]);
    expect(spec.money!.payBy, DateTime.utc(2027, 6));
    expect(spec.storedFee!.fee.total, 12500);
    expect(spec.storedFee!.rules!.perGroup, 1000);
  });
}
