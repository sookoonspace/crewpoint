import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/money/domain/group_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';
import 'package:crewpoint_app/app/features/money/presentation/widgets/payments_section.dart';
import 'package:crewpoint_app/app/features/registration/domain/my_registration.dart';
import 'package:crewpoint_app/l10n/gen/app_localizations_en.dart';

/// #328: a family's money as `getMyRegistration` returns it, Zelle and
/// check reports, and the report form's checks (Req 16a), as the server
/// makes them (`functions/src/money/reports.ts`).
void main() {
  setUpAll(() => initializeDateFormatting('en'));
  final raw = <String, Object?>{
    'currency': 'USD',
    'fee': {
      'lines': [
        {
          'personId': 'p1',
          'name': 'Amit',
          'category': 'Adult',
          'amount': 15000,
        },
        {'personId': 'p2', 'name': 'Riya', 'category': 'Child', 'amount': 0},
      ],
      'addOns': [
        {'sessionId': 's1', 'name': 'Amit', 'amount': 4000},
      ],
      'groupPrice': 2000,
      'capApplied': 0,
      'adjustments': -1000,
      'total': 20000,
    },
    'noFee': false,
    'donation': {'pledged': 5100, 'received': 0},
    'paid': 10000,
    'refunded': 0,
    'pending': 5000,
    'balanceDue': 10000,
    'amountToPay': 15100,
    'refundDue': 0,
    'status': 'partlyPaid',
    'payments': [
      {
        'id': 'l1',
        'kind': 'payment',
        'method': 'cash',
        'amount': 10000,
        'at': 1,
      },
      {'id': 'l2', 'kind': 'refund', 'method': 'card', 'amount': 500, 'at': 2},
    ],
    'reports': [
      {
        'id': 'r1',
        'method': 'zelle',
        'amount': 5000,
        'sentOn': '2027-02-10',
        'senderName': 'A Patel',
        'status': 'pending',
      },
      {
        'id': 'r2',
        'method': 'check',
        'amount': 3000,
        'sentOn': '2027-02-01',
        'checkNumber': '7',
        'status': 'rejected',
        'reason': 'Bounced',
      },
      {'id': 'r3', 'method': 'card', 'amount': 1, 'status': 'pending'},
    ],
    'ways': {
      'methods': ['card', 'zelle', 'check'],
      'zelle': {'to': 'pay@example.org', 'name': 'Committee'},
      'check': {'payee': 'Committee', 'address': '1 Main St'},
      'refundPolicy': {
        'steps': [
          {
            'until': DateTime.utc(2027, 6, 1, 12).millisecondsSinceEpoch,
            'percent': 100,
          },
        ],
        'afterPercent': 0,
      },
    },
  };

  test(
    'a family\'s money reads the fee by person, payments, reports and ways to pay',
    () {
      final m = MyMoney.tryParse(raw)!;
      expect(m.lines.map((l) => (l.name, l.category, l.amount)), [
        ('Amit', 'Adult', 15000),
        ('Riya', 'Child', 0),
      ]);
      // The group price, add-ons and adjustments as one line.
      expect(m.extras, 5000);
      expect(m.grandTotal, 25100);
      expect(m.status, PaymentStatus.partlyPaid);
      expect((m.paid, m.pending, m.amountToPay), (10000, 5000, 15100));
      expect(m.payments.map((p) => (p.id, p.refund)), [
        ('l1', false),
        ('l2', true),
      ]);
      // A report with a method families cannot report is dropped.
      expect(m.reports.map((r) => (r.id, r.status)), [
        ('r1', ReportStatus.pending),
        ('r2', ReportStatus.rejected),
      ]);
      expect(m.reports.last.reason, 'Bounced');
      expect(m.reports.first.sentDate, DateTime(2027, 2, 10));
      expect((m.offersZelle, m.offersCheck), (true, true));
      expect(
        (m.zelleTo, m.zelleName, m.checkPayee, m.checkAddress),
        ('pay@example.org', 'Committee', 'Committee', '1 Main St'),
      );
      expect(m.refundPolicy!.steps.single.percent, 100);
    },
  );

  test('no fee, no money; My registration carries it', () {
    expect(MyMoney.tryParse(null), isNull);
    expect(MyMoney.tryParse(const {'fee': null}), isNull);
    final view = MyRegistrationView.fromMap({'title': 'C', 'money': raw});
    expect(view.money?.total, 20000);
    expect(MyRegistrationView.fromMap(const {'title': 'C'}).money, isNull);
  });

  test('Finance\'s group money lists its pending reports', () {
    final m = GroupMoney.tryParse({
      'registrationId': 'reg1',
      'fee': const {'total': 30000},
      'reports': raw['reports'],
    })!;
    expect(m.reports.map((r) => r.id), ['r1', 'r2']);
  });

  group('the report form (Req 16a)', () {
    final today = DateTime(2027, 2, 10, 15);
    Set<ReportProblem> check({
      ReportMethod method = ReportMethod.zelle,
      String amount = '300',
      DateTime? sentOn,
      String number = '',
      int due = 30000,
    }) => reportProblems(
      method: method,
      amountText: amount,
      sentOn: sentOn ?? DateTime(2027, 2, 10),
      checkNumber: number,
      amountToPay: due,
      today: today,
    );

    test('a good report has none', () => expect(check(), isEmpty));
    test('refuses \$0 or less and anything unreadable', () {
      expect(check(amount: '0'), {ReportProblem.amount});
      expect(check(amount: '-5'), {ReportProblem.amount});
      expect(check(amount: 'abc'), {ReportProblem.amount});
    });
    test('refuses more than 10 times what is due', () {
      expect(check(amount: '3000'), isEmpty);
      expect(check(amount: '3000.01'), {ReportProblem.tooMuch});
    });
    test('refuses a date after today', () {
      expect(check(sentOn: DateTime(2027, 2, 11)), {ReportProblem.date});
      expect(check(sentOn: DateTime(2027, 1, 2)), isEmpty);
    });
    test('a check needs its number', () {
      expect(check(method: ReportMethod.check), {ReportProblem.checkNumber});
      expect(check(method: ReportMethod.check, number: '1043'), isEmpty);
    });
    test('dates go to the server as YYYY-MM-DD', () {
      expect(isoDate(DateTime(2027, 2, 3)), '2027-02-03');
    });
  });

  test('the refund policy in one line, dates in the event\'s zone', () {
    final s = MoneyStrings(AppLocalizationsEn());
    final policy = RefundPolicy.tryParse(
      (raw['ways']! as Map)['refundPolicy'],
    )!;
    expect(
      refundPolicyLine(s, policy, timeZone: 'America/Chicago', locale: 'en'),
      'Refunds: 100% until Jun 1, 2027, 0% after that',
    );
  });
}
