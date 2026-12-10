import 'dart:async';

import 'package:crewpoint_app/app/core/services/payment_service.dart';

/// Records the payment pages opened and closed (#330), returning to the
/// app as a phone does unless [returnTo] says otherwise.
class FakePaymentService implements IPaymentService {
  final opened = <Uri>[];
  int closed = 0;

  /// Whether opening works; false makes it fail.
  bool opens = true;

  /// When set, opening waits for it, as a slow device would.
  Completer<void>? hold;

  @override
  String returnTo = 'app';

  @override
  Future<bool> open(Uri url) async {
    await hold?.future;
    if (!opens) return false;
    opened.add(url);
    return true;
  }

  @override
  Future<void> close() async => closed++;
}
