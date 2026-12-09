import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/money/domain/money_account.dart';

/// The event's Stripe account status, live (#329). Rules let only money.read
/// read it, so watch it only for them.
final stripeStatusProvider = StreamProvider.autoDispose
    .family<StripeStatus, String>(
      (ref, eventId) => ref
          .watch(firestoreProvider)
          .doc('events/$eventId/moneyAccount/current')
          .snapshots()
          .map((doc) => StripeStatus.parse(doc.data()?['status'])),
    );

/// Whether the event has an account (connected, Ready or not).
final stripeConnectedProvider = StreamProvider.autoDispose.family<bool, String>(
  (ref, eventId) => ref
      .watch(firestoreProvider)
      .doc('events/$eventId/moneyAccount/current')
      .snapshots()
      .map((doc) => doc.data()?['accountId'] is String),
);
