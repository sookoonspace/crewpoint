import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/features/money/domain/group_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';
import 'package:crewpoint_app/app/features/registration/domain/committee.dart';

/// #327: the money views `getGroupRegistration` and
/// `getRegistrationSummary` return to money.read, read as the server
/// writes them (`groupMoney` and `moneyLine` in
/// `functions/src/registration/committee.ts`).
void main() {
  final raw = <String, Object?>{
    'registrationId': 'r1',
    'currency': 'USD',
    'fee': {
      'lines': [
        {
          'personId': 'p1',
          'name': 'Asha',
          'amount': 15000,
          'categoryId': 'adult',
        },
        {'personId': 'p2', 'name': 'Riya', 'amount': 0, 'uncategorised': true},
      ],
      'groupPrice': 2000,
      'capApplied': 1000,
      'addOns': [
        {'sessionId': 's1', 'personId': 'p1', 'name': 'Asha', 'amount': 4000},
      ],
      'adjustments': -500,
      'total': 19500,
      'pricedAt': 1,
      'rules': {'perGroup': 2000, 'groupCap': null},
    },
    'adjustments': [
      {
        'amount': -500,
        'reason': 'Volunteer',
        'by': 'Olivia',
        'at': 1796839390091,
      },
    ],
    'noFee': false,
    'paid': 10000,
    'refunded': 0,
    'pending': 2500,
    'donation': {'pledged': 5000, 'received': 0},
    'balanceDue': 9500,
    'amountToPay': 14500,
    'outstanding': 7000,
    'refundDue': 0,
    'status': 'partlyPaid',
    'history': [
      {
        'id': 'h1',
        'kind': 'payment',
        'method': 'check',
        'amount': 10000,
        'feePart': 10000,
        'donationPart': 0,
        'reference': '1043',
        'reason': null,
        'by': 'Olivia',
        'at': 1796839390091,
      },
      {'id': 'h2', 'kind': 'adjustment', 'amount': 0, 'by': '', 'noFee': true},
      {'id': 'h3', 'kind': 'adjustment', 'amount': 2500, 'newPrices': true},
      {'id': 'h4', 'kind': 'somethingNew', 'amount': 1},
    ],
    'atNewPrices': 22000,
  };

  test('a group\'s money reads every figure, line and history entry', () {
    final m = GroupMoney.tryParse(raw)!;
    expect(m.registrationId, 'r1');
    expect(m.total, 19500);
    expect(m.status, PaymentStatus.partlyPaid);
    expect(m.lines.map((l) => (l.name, l.amount)), [
      ('Asha', 15000),
      ('Riya', 0),
    ]);
    expect(m.lines.last.uncategorised, isTrue);
    expect((m.groupPrice, m.capApplied), (2000, 1000));
    expect(m.addOns.single.amount, 4000);
    expect(m.adjustments.single.reason, 'Volunteer');
    expect(m.adjustments.single.at, isNotNull);
    expect(
      (m.paid, m.pending, m.amountToPay, m.outstanding),
      (10000, 2500, 14500, 7000),
    );
    expect((m.donationPledged, m.donationReceived), (5000, 0));
    // The fee before Finance's changes: lines, group price, cap, add-ons.
    expect(m.priced, 15000 + 2000 - 1000 + 4000);
    expect(m.atNewPrices, 22000);
  });

  test('history keeps known kinds only, with No fee and new prices marked', () {
    final h = GroupMoney.tryParse(raw)!.history;
    expect(h.map((e) => e.id), ['h1', 'h2', 'h3']);
    expect(h.first.reference, '1043');
    expect(h.first.method, 'check');
    expect(h[1].noFee, isTrue);
    expect(h[2].newPrices, isTrue);
  });

  test('a group owing nothing yet has no status; no money is null', () {
    expect(GroupMoney.tryParse({...raw, 'status': null})!.status, isNull);
    expect(GroupMoney.tryParse(null), isNull);
    expect(GroupMoney.tryParse(const {'fee': <String, Object?>{}}), isNull);
  });

  test('the group page reads a registration and its money, either missing', () {
    final both = GroupRegistrationView.fromMap({
      'registration': const {'registrationId': 'r1', 'status': 'submitted'},
      'money': raw,
    });
    expect(both.registration?.registrationId, 'r1');
    expect(both.money?.total, 19500);
    final byHand = GroupRegistrationView.fromMap({
      'registration': null,
      'money': raw,
    });
    expect(byHand.registration, isNull);
    expect(byHand.money, isNotNull);
    expect(
      GroupRegistrationView.fromMap(const {'registration': null}).money,
      isNull,
    );
  });

  test('the summary\'s money line, only when the server sends it', () {
    final s = RegistrationSummary.fromMap(const {
      'money': {
        'currency': 'USD',
        'billed': 255000,
        'paid': 165000,
        'pending': 30000,
        'outstanding': 60000,
        'refundDue': 0,
      },
    });
    expect(
      (s.money!.billed, s.money!.paid, s.money!.pending, s.money!.outstanding),
      (255000, 165000, 30000, 60000),
    );
    expect(RegistrationSummary.fromMap(const {'money': null}).money, isNull);
  });
}
