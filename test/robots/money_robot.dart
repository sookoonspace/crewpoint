import 'package:flutter/material.dart';

import 'roles_robot.dart';

/// Drives a group's Money section (#327): Record payment, Adjust fee, No
/// fee and Apply new prices, on the group's registration page.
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

  Future<void> applyNewPrices() async {
    await tap(const Key('$_k.applyNewPrices'));
    await tap(const Key('$_k.confirm.go'));
    await finishTransition();
  }
}
