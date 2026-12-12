// Spec #321 Req 2, 9, 10, 29a, 30, 41; Testing Strategy 1 (#327): the same
// money-state cases as the server (functions/test/money/state.test.ts).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';

void main() {
  final fixture =
      jsonDecode(
            File(
              'functions/test/fixtures/money_state_cases.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;

  group('allocatePayment', () {
    for (final raw in fixture['allocation'] as List) {
      final c = raw as Map<String, dynamic>;
      test(c['name'] as String, () {
        final split = allocatePayment(
          c['amount'] as int,
          balanceDue: c['balanceDue'] as int,
          donationOwed: c['donationOwed'] as int,
        );
        final expected = c['expected'] as Map<String, dynamic>;
        expect(split.feePart, expected['feePart']);
        expect(split.donationPart, expected['donationPart']);
      });
    }
  });

  group('processingHelpFor', () {
    for (final raw in fixture['processingHelp'] as List) {
      final c = raw as Map<String, dynamic>;
      test(c['name'] as String, () {
        expect(processingHelpFor(c['total'] as int), c['expected']);
      });
    }
  });

  group('moneyState', () {
    for (final raw in fixture['state'] as List) {
      final c = raw as Map<String, dynamic>;
      test(c['name'] as String, () {
        final f = c['figures'] as Map<String, dynamic>;
        int n(String k) => (f[k] as int?) ?? 0;
        bool b(String k) => (f[k] as bool?) ?? false;
        final state = moneyState(
          MoneyFigures(
            fee: n('fee'),
            noFee: b('noFee'),
            paid: n('paid'),
            refunded: n('refunded'),
            pending: n('pending'),
            donationPledged: n('donationPledged'),
            donationReceived: n('donationReceived'),
            disputeOpen: b('disputeOpen'),
            cancelled: b('cancelled'),
            refundRequest: RefundRequestState.parse(f['refundRequest']),
            refundRequested: n('refundRequested'),
          ),
        );
        final e = c['expected'] as Map<String, dynamic>;
        expect(state.balanceDue, e['balanceDue']);
        expect(state.amountToPay, e['amountToPay']);
        expect(state.outstanding, e['outstanding']);
        expect(state.refundDue, e['refundDue']);
        expect(state.status.name, e['status']);
        expect(
          owesReminder(state, atCheckIn: b('atCheckIn'), pending: n('pending')),
          e['remind'],
        );
      });
    }
  });

  test('a payment status reads from its server name, unknown as null', () {
    expect(PaymentStatus.tryParse('partlyPaid'), PaymentStatus.partlyPaid);
    expect(PaymentStatus.tryParse('noFee'), PaymentStatus.noFee);
    expect(PaymentStatus.tryParse('bogus'), isNull);
    expect(PaymentStatus.tryParse(null), isNull);
  });
}
