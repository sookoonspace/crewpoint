import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../harness/sign_in_harness.dart';

/// Drives My registration's Payments section (#328) over [SignInHarness]:
/// copying the Zelle and check details and reporting a payment.
class PaymentsRobot {
  PaymentsRobot(this.tester, this.h);

  final WidgetTester tester;
  final SignInHarness h;

  static const k = 'registration.mine.payments';

  Future<void> tap(Key key) => h.tap(tester, key);
  Future<void> type(Key key, String text) => h.type(tester, key, text);

  /// "I paid by Zelle": [amount] as typed (the balance is filled in) and
  /// the sender's name, then Send.
  Future<void> reportZelle({String? amount, String? sender}) async {
    await tap(const Key('$k.reportZelle'));
    if (amount != null) await type(const Key('$k.sheet.amount'), amount);
    if (sender != null) await type(const Key('$k.sheet.sender'), sender);
    await tap(const Key('$k.sheet.send'));
  }

  /// "I'm mailing a check" with its [number].
  Future<void> reportCheck({String? amount, String number = ''}) async {
    await tap(const Key('$k.reportCheck'));
    if (amount != null) await type(const Key('$k.sheet.amount'), amount);
    await type(const Key('$k.sheet.checkNumber'), number);
    await tap(const Key('$k.sheet.send'));
  }

  /// Change donation (#331): a suggested amount in cents, or [other] typed,
  /// or [none] for "No, thank you", then Save.
  Future<void> changeDonation({
    int? amount,
    String? other,
    bool none = false,
    bool help = false,
  }) async {
    await tap(const Key('$k.donation.change'));
    if (amount != null) await tap(Key('$k.donation.sheet.amount.$amount'));
    if (other != null) {
      await tap(const Key('$k.donation.sheet.other'));
      await type(const Key('$k.donation.sheet.other.amount'), other);
    }
    if (none) await tap(const Key('$k.donation.sheet.none'));
    if (help) await tap(const Key('$k.donation.sheet.processingHelp'));
    await tap(const Key('$k.donation.sheet.save'));
  }

  /// Download receipt [number] (#332) under its payment.
  Future<void> downloadReceipt(String number) => tap(Key('$k.receipt.$number'));
}
