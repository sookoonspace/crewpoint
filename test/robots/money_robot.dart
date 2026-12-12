import 'package:flutter/material.dart';

import 'roles_robot.dart';

/// Drives a group's Money section (#327, #328): Record payment, Adjust fee,
/// No fee, Apply new prices and reported payments, on the group's
/// registration page.
class MoneyRobot extends RolesRobot {
  MoneyRobot(super.tester);

  static const _k = 'registration.money';

  /// Records [amount] (as typed, such as `150`) by [method], with an
  /// optional [reference].
  Future<void> recordPayment(
    String amount, {
    String method = 'cash',
    String? reference,
  }) async {
    await tap(const Key('$_k.record'));
    await finishTransition();
    await typeInto(const Key('$_k.recordSheet.amount'), amount);
    await tap(Key('$_k.recordSheet.$method'));
    if (reference != null) {
      await typeInto(const Key('$_k.recordSheet.reference'), reference);
    }
    await tap(const Key('$_k.recordSheet.save'));
    await finishTransition();
  }

  /// Takes [amount] off the fee (or adds it with [add]) for [reason].
  Future<void> adjustFee(
    String amount, {
    required String reason,
    bool add = false,
  }) async {
    await tap(const Key('$_k.adjust'));
    await finishTransition();
    await tap(Key('$_k.adjustSheet.${add ? 'add' : 'take'}'));
    await typeInto(const Key('$_k.adjustSheet.amount'), amount);
    await typeInto(const Key('$_k.adjustSheet.reason'), reason);
    await tap(const Key('$_k.adjustSheet.save'));
    await finishTransition();
  }

  /// Turns No fee on or off, confirming.
  Future<void> toggleNoFee() async {
    await tap(const Key('$_k.noFee'));
    await tap(const Key('$_k.confirm.go'));
    await finishTransition();
  }

  /// Confirms report [id] with the [received] amount (as typed), [donation]
  /// of it toward the donation (#328).
  Future<void> confirmReport(
    String id, {
    String? received,
    String? donation,
  }) async {
    await tap(Key('$_k.reports.$id.confirm'));
    await finishTransition();
    if (received != null) {
      await typeInto(const Key('$_k.reports.confirmSheet.amount'), received);
    }
    if (donation != null) {
      await typeInto(const Key('$_k.reports.confirmSheet.donation'), donation);
    }
    await tap(const Key('$_k.reports.confirmSheet.save'));
    await finishTransition();
  }

  /// Rejects report [id] for [reason] (#328).
  Future<void> rejectReport(String id, {required String reason}) async {
    await tap(Key('$_k.reports.$id.reject'));
    await finishTransition();
    await typeInto(const Key('$_k.reports.rejectSheet.reason'), reason);
    await tap(const Key('$_k.reports.rejectSheet.save'));
    await finishTransition();
  }

  Future<void> applyNewPrices() async {
    await tap(const Key('$_k.applyNewPrices'));
    await tap(const Key('$_k.confirm.go'));
    await finishTransition();
  }

  /// Refunds through the Refund sheet (#333), opened from the refund
  /// request's card ([fromRequest]) or the Refund button: [amount] as
  /// typed (left as suggested when null), [method], a [reference] and
  /// [fromDonation].
  Future<void> refund({
    String? amount,
    String method = 'cash',
    String? reference,
    String? fromDonation,
    bool fromRequest = false,
  }) async {
    await tap(Key(fromRequest ? '$_k.refundRequest.refund' : '$_k.refund'));
    await finishTransition();
    await tap(Key('$_k.refundSheet.$method'));
    if (amount != null) {
      await typeInto(const Key('$_k.refundSheet.amount'), amount);
    }
    if (reference != null) {
      await typeInto(const Key('$_k.refundSheet.reference'), reference);
    }
    if (fromDonation != null) {
      await typeInto(const Key('$_k.refundSheet.donation'), fromDonation);
    }
    await tap(const Key('$_k.refundSheet.save'));
    await finishTransition();
  }

  /// Dismisses the open refund request for [reason] (#333).
  Future<void> dismissRequest(String reason) async {
    await tap(const Key('$_k.refundRequest.dismiss'));
    await finishTransition();
    await typeInto(const Key('$_k.dismiss.reason'), reason);
    await tap(const Key('$_k.dismiss.go'));
    await finishTransition();
  }
}
