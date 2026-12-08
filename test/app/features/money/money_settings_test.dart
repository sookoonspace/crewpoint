// Spec #321 Req 1, 3, 15, 44 (#325): an event's money settings as the app
// reads, edits and sends them.
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';

void main() {
  final jun1 = DateTime.utc(2027, 6);
  final jul1 = DateTime.utc(2027, 7);

  group('amounts', () {
    test('typed amounts become cents', () {
      expect(parseAmount('150'), 15000);
      expect(parseAmount('150.5'), 15050);
      expect(parseAmount(r' $1,500.00 '), 150000);
      expect(parseAmount('0'), 0);
    });

    test('anything else is not an amount', () {
      for (final t in ['', '-5', '1.234', 'free', '100000.01']) {
        expect(parseAmount(t), isNull, reason: t);
      }
    });

    test('cents show without trailing zeros when whole', () {
      expect(amountText(15000), '150');
      expect(amountText(15050), '150.50');
      expect(amountText(5), '0.05');
    });
  });

  group('MoneySettings.fromMaps', () {
    test('nothing stored and no template is nothing set', () {
      final m = MoneySettings.fromMaps(null, null);
      expect(m.hasPrices, isFalse);
      expect(m.methods, isEmpty);
      expect(m.refundPolicy, isNull);
    });

    test(
      "the template's ways to pay apply until the event chooses its own",
      () {
        const template = {
          'methods': {'card': true, 'zelle': true, 'atCheckIn': true},
        };
        expect(MoneySettings.fromMaps(null, template).methods, {
          MoneyMethod.card,
          MoneyMethod.zelle,
          MoneyMethod.atCheckIn,
        });
        final own = MoneySettings.fromMaps(const {
          'methods': {
            'card': {'on': false},
          },
        }, template);
        expect(own.methods, {MoneyMethod.zelle, MoneyMethod.atCheckIn});
      },
    );

    test('what the server saved reads back the same as it was sent', () {
      final sent = MoneySettings(
        byCategory: const {'adult': 15000, 'child': 0},
        groupCap: 60000,
        tiers: [
          PriceTier(
            until: jun1,
            label: const LocalText('Early-bird', gu: 'વહેલી નોંધણી'),
            byCategory: const {'adult': 12500},
          ),
        ],
        addOns: const {'dinner': 2500},
        methods: const {MoneyMethod.zelle, MoneyMethod.cash},
        zelleTo: 'treasurer@example.org',
        zelleName: 'Sample Nonprofit',
        payBy: jul1,
        partPayments: true,
        partMinimum: 5000,
        donation: true,
        donationHeading: const LocalText('Support the convention'),
        suggested: const [2500, 5100],
        refundPolicy: RefundPolicy(
          steps: [RefundStep(until: jun1, percent: 100)],
          keepCardFee: true,
        ),
        legalName: 'Sample Nonprofit Inc.',
        ein: '12-3456789',
        charity501c3: true,
        prefix: 'DGC-2027',
      );
      final back = MoneySettings.fromMaps(sent.toMap(), null);
      expect(back, sent);
      expect(back.hasPrices, isTrue);
    });

    test('key order never makes equal settings differ', () {
      const a = MoneySettings(byCategory: {'adult': 1, 'child': 2});
      const b = MoneySettings(byCategory: {'child': 2, 'adult': 1});
      expect(a, b);
    });
  });

  group('problems', () {
    test('a complete setup has none', () {
      expect(const MoneySettings().problems, isEmpty);
    });

    test('each problem is flagged for its field', () {
      final m = MoneySettings(
        methods: const {MoneyMethod.zelle, MoneyMethod.check},
        partPayments: true,
        donation: true,
        tiers: [
          PriceTier(until: jul1, label: const LocalText('Late')),
          PriceTier(until: jun1, label: const LocalText(' ')),
        ],
        refundPolicy: RefundPolicy(
          steps: [
            RefundStep(until: jul1, percent: 50),
            RefundStep(until: jun1, percent: 101),
          ],
        ),
        ein: '123',
        prefix: '-X',
        charity501c3: true,
      );
      expect(m.problems, MoneyProblem.values.toSet());
    });
  });

  test('money is offered only in currencies with cents that Stripe takes', () {
    expect(moneyCurrencySupported('USD'), isTrue);
    expect(moneyCurrencySupported('INR'), isTrue);
    expect(moneyCurrencySupported('JPY'), isFalse);
    expect(moneyCurrencySupported(null), isTrue);
  });
}
