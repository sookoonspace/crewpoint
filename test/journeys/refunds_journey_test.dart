import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/core/services/i_auth_service.dart';
import 'package:crewpoint_app/app/features/money/domain/group_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/registration/domain/committee.dart';
import 'package:crewpoint_app/app/features/registration/domain/my_registration.dart';

import '../harness/fake_qr.dart';
import '../harness/roles_harness.dart';
import '../harness/sign_in_harness.dart';
import '../robots/money_robot.dart';

/// #333 (Spec #321 Req 31-33, 33c, 35; C-06, C-10, C-13): a family cancels
/// and sees the refund the policy gives; Finance refunds or dismisses the
/// request from the group's registration page, works through the Refund
/// due list, and the Owner cancels an event. The server side is in
/// `functions/test/money/refunds.test.ts`.
void main() {
  group('a family cancels (Req 32)', () {
    const slug = SignInHarness.slug;
    const mine = 'registration.mine';
    const sheet = '$mine.cancelSheet';

    MyRegistrationView view({
      String status = 'submitted',
      int? cancelRefund = 15000,
      int donationReceived = 0,
      RefundRequest? request,
      DateTime? deadline,
    }) => MyRegistrationView(
      title: 'Convention 2027',
      timeZone: 'America/Chicago',
      deadline: deadline,
      registration: MyRegistration(
        status: status,
        groupName: 'Patels',
        people: const [MyPerson(id: 'p1', name: 'Asha')],
      ),
      money: MyMoney(
        currency: 'USD',
        total: 30000,
        status: PaymentStatus.paid,
        paid: 30000,
        donationPledged: donationReceived,
        donationReceived: donationReceived,
        cancelRefund: cancelRefund,
        refundRequest: request,
      ),
    );

    Future<SignInHarness> openMine(
      WidgetTester tester,
      MyRegistrationView v, {
      Size size = const Size(400, 2400),
      bool dark = false,
      Locale? locale,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = SignInHarness(
        signedInAs: const AuthUser(uid: 'asha', email: 'asha@example.com'),
      );
      h.calls.myRegistrations[slug] = v;
      await h.pump(tester, '/e/$slug/registration', dark: dark, locale: locale);
      return h;
    }

    Future<void> tapKey(WidgetTester tester, Key key) async {
      await tester.ensureVisible(find.byKey(key));
      await tester.tap(find.byKey(key));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('C-13 the cancel sheet shows the policy\'s refund before '
        'cancelling; afterwards the request shows', (tester) async {
      final h = await openMine(tester, view(donationReceived: 5000));
      h.calls.viewAfterCancel[slug] = view(
        status: 'cancelled',
        request: const RefundRequest(amount: 15000, percent: 50),
      );
      await tapKey(tester, const Key('$mine.cancel'));
      expect(
        find.text(
          'Under the refund policy you\'d get \$150 back. The organizer '
          'sends refunds, so nothing comes back on its own.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('$sheet.donation')), findsOneWidget);

      await tapKey(tester, const Key('$sheet.confirm'));
      expect(h.calls.cancelledMine, [slug]);
      expect(
        find.text('Refund requested: \$150. The organizer will send it.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('$mine.cancel')), findsNothing);
      await h.finish(tester);
    });

    testWidgets('Keep my registration cancels nothing; nothing back under '
        'the policy says so', (tester) async {
      final h = await openMine(tester, view(cancelRefund: 0));
      await tapKey(tester, const Key('$mine.cancel'));
      expect(
        find.text(
          'Under the refund policy nothing comes back if you cancel now. '
          'The organizer may still decide otherwise.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('$sheet.donation')), findsNothing);
      await tapKey(tester, const Key('$sheet.keep'));
      expect(h.calls.cancelledMine, isEmpty);
      await h.finish(tester);
    });

    testWidgets('offline it asks nothing; after the deadline it is refused '
        'with the reason', (tester) async {
      final h = await openMine(tester, view(cancelRefund: null));
      await tapKey(tester, const Key('$mine.cancel'));
      expect(find.byKey(const Key('$sheet.refund')), findsNothing);
      h.connectivity.online = false;
      await tapKey(tester, const Key('$sheet.confirm'));
      expect(
        find.text('You\'re offline. Cancelling needs a connection.'),
        findsOneWidget,
      );
      expect(h.calls.cancelledMine, isEmpty);
      h.connectivity.online = true;
      h.calls.cancelRefusal = 'closed';
      await tapKey(tester, const Key('$sheet.confirm'));
      expect(
        find.text(
          'Registration is closed. Please contact the organizer to cancel.',
        ),
        findsOneWidget,
      );
      await h.finish(tester);
    });

    testWidgets('no Cancel after the deadline or once cancelled; a dismissed '
        'request shows its reason', (tester) async {
      final h = await openMine(
        tester,
        view(
          status: 'cancelled',
          request: const RefundRequest(
            amount: 0,
            status: RefundRequestStatus.dismissed,
            reason: 'Past the refund date',
          ),
        ),
      );
      expect(find.byKey(const Key('$mine.cancel')), findsNothing);
      expect(find.text('No refund: Past the refund date'), findsOneWidget);
      await h.finish(tester);

      final late = await openMine(
        tester,
        view(deadline: DateTime.now().subtract(const Duration(days: 1))),
      );
      expect(find.byKey(const Key('$mine.cancel')), findsNothing);
      await late.finish(tester);
    });

    testWidgets('the cancel sheet works at 320 px, 200% text, in dark mode '
        'and Gujarati', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await openMine(
        tester,
        view(donationReceived: 5000),
        size: const Size(320, 6000),
        dark: true,
        locale: const Locale('gu'),
      );
      await tapKey(tester, const Key('$mine.cancel'));
      expect(find.text('નોંધણી રદ કરો'), findsOneWidget);
      expect(find.textContaining('રિફંડ નીતિ મુજબ'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final button = tester.getSize(find.byKey(const Key('$sheet.confirm')));
      expect(button.height, greaterThanOrEqualTo(48));
      await h.finish(tester);
    });
  });

  group('Finance (Req 33, 33c, 35)', () {
    late RolesHarness harness;
    const e = 'events/${RolesHarness.eventId}';
    const base = '/dashboard/event/${RolesHarness.eventId}';
    const m = 'registration.money';

    /// The Patels cancelled after paying $300 by card; the policy gives $150.
    GroupMoney cancelled({
      RefundRequest? request = const RefundRequest(amount: 15000, percent: 50),
      int cardRefundable = 30000,
      int donationReceived = 0,
    }) => GroupMoney(
      registrationId: 'r1',
      currency: 'USD',
      total: 30000,
      status: PaymentStatus.paid,
      lines: const [
        FeeLineView(personId: 'p1', name: 'Asha Patel', amount: 15000),
        FeeLineView(personId: 'p2', name: 'Ravi Patel', amount: 15000),
      ],
      paid: 30000,
      donationReceived: donationReceived,
      donationPledged: donationReceived,
      refundDue: request?.open ?? false ? request!.amount : 0,
      refundRequest: request,
      cardRefundable: cardRefundable,
    );

    Future<MoneyRobot> open(
      WidgetTester tester, {
      String as = 'fin',
      String location = '$base/people/registration/g1',
      GroupMoney? money,
      Size size = const Size(375, 3000),
      bool dark = false,
      Locale? locale,
      List<String>? deskPermissions,
      RefundsDue? refunds,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      harness = RolesHarness(signedInAs: as, initialLocation: location);
      addTearDown(() async => harness.database.close());
      await harness.seed(
        roles: const {
          'owner': ['owner'],
          'fin': ['finance'],
          'desk': ['crewMember'],
        },
      );
      await harness.firestore.doc('$e/members/desk').update({
        'permissions':
            deskPermissions ?? ['registrations.manage', 'participants.read'],
      });
      await harness.firestore.doc('$e/groups/g1').set({
        'name': 'Patels',
        'sortName': 'patels',
        'adultUids': <String>[],
        'registrationId': 'r1',
        'registrationStatus': 'cancelled',
        'paymentStatus': 'paid',
      });
      harness.calls.groupRegistrations['g1'] = const GroupRegistration(
        registrationId: 'r1',
        status: 'cancelled',
        contactName: 'Asha Patel',
      );
      harness.calls.groupMoney['g1'] = money ?? cancelled();
      if (refunds != null) {
        harness.calls.refundsDue[RolesHarness.eventId] = refunds;
      }
      await tester.pumpWidget(
        harness.buildApp(
          overrides: [qrRendererProvider.overrideWithValue(FakeQrRenderer())],
          themeMode: dark ? ThemeMode.dark : null,
          locale: locale,
        ),
      );
      final robot = MoneyRobot(tester);
      await robot.settle();
      return robot;
    }

    testWidgets('C-06 Finance refunds a cancelled family\'s request: the '
        'suggestion is filled in, a check needs its number', (tester) async {
      final robot = await open(tester, money: cancelled(cardRefundable: 0));
      await robot.expectFound(const Key('$m.refundDue.open'));
      expect(
        find.text('Refund request: \$150 (50% under the refund policy)'),
        findsOneWidget,
      );

      await robot.tap(const Key('$m.refundRequest.refund'));
      await robot.finishTransition();
      expect(find.text('150'), findsOneWidget);
      // Card isn't offered with nothing left on cards.
      robot.expectHidden(const Key('$m.refundSheet.card'));
      await robot.tap(const Key('$m.refundSheet.check'));
      await robot.tap(const Key('$m.refundSheet.save'));
      expect(
        find.text('Add the check number or Zelle confirmation.'),
        findsOneWidget,
      );
      expect(harness.calls.moneyActions, isEmpty);
      await robot.typeInto(const Key('$m.refundSheet.reference'), '501');
      await robot.tap(const Key('$m.refundSheet.save'));
      await robot.finishTransition();

      final sent = harness.calls.moneyActions.single;
      expect(sent, containsPair('action', 'issueRefund'));
      expect(sent, containsPair('amount', 15000));
      expect(sent, containsPair('method', 'check'));
      expect(sent, containsPair('reference', '501'));
      expect(sent, containsPair('donationPart', 0));
      await robot.expectFound(const Key('$m.refundDue.refunded'));
      expect(find.text('The refund request was refunded.'), findsOneWidget);
      await robot.finish();
    });

    testWidgets('a card refund goes back to the card, never more than is '
        'left on it; the donation only when chosen', (tester) async {
      final robot = await open(
        tester,
        money: cancelled(cardRefundable: 10000, donationReceived: 5000),
      );
      await robot.tap(const Key('$m.refund'));
      await robot.finishTransition();
      expect(
        find.text(
          'Goes back to the card it was paid with, up to \$100. It can take '
          '5 to 10 days to arrive.',
        ),
        findsOneWidget,
      );
      await robot.tap(const Key('$m.refundSheet.save'));
      expect(
        find.text('That\'s more than is left on the card payments.'),
        findsOneWidget,
      );
      expect(harness.calls.moneyActions, isEmpty);
      await robot.typeInto(const Key('$m.refundSheet.amount'), '100');
      await robot.typeInto(const Key('$m.refundSheet.donation'), '20');
      await robot.tap(const Key('$m.refundSheet.save'));
      await robot.finishTransition();
      final sent = harness.calls.moneyActions.single;
      expect(sent, containsPair('method', 'card'));
      expect(sent, containsPair('amount', 10000));
      expect(sent, containsPair('donationPart', 2000));
      expect(sent['reference'], isNull);
      await robot.finish();
    });

    testWidgets('Dismiss request asks for a reason', (tester) async {
      final robot = await open(tester);
      await robot.dismissRequest('Gave their place to a friend');
      final sent = harness.calls.moneyActions.single;
      expect(sent, containsPair('action', 'dismissRefundRequest'));
      expect(sent, containsPair('reason', 'Gave their place to a friend'));
      expect(
        find.text('Request dismissed: Gave their place to a friend'),
        findsOneWidget,
      );
      robot.expectHidden(const Key('$m.refundRequest.dismiss'));
      await robot.finish();
    });

    testWidgets('money.read without money.refund sees the request but no '
        'Refund or Dismiss', (tester) async {
      final robot = await open(
        tester,
        as: 'desk',
        deskPermissions: ['money.read', 'money.record', 'participants.read'],
      );
      await robot.expectFound(const Key('$m.refundRequest'));
      robot
        ..expectHidden(const Key('$m.refundRequest.refund'))
        ..expectHidden(const Key('$m.refundRequest.dismiss'))
        ..expectHidden(const Key('$m.refund'));
      await robot.finish();
    });

    testWidgets('the Refund sheet works at 320 px, 200% text, in dark mode '
        'and Gujarati', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final robot = await open(
        tester,
        size: const Size(320, 8000),
        dark: true,
        locale: const Locale('gu'),
        money: cancelled(donationReceived: 5000),
      );
      await robot.tap(const Key('$m.refundRequest.refund'));
      await robot.finishTransition();
      expect(find.text('રિફંડની રીત'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final save = tester.getSize(find.byKey(const Key('$m.refundSheet.save')));
      expect(save.height, greaterThanOrEqualTo(48));
      await robot.finish();
    });

    testWidgets('the Refund due list shows every group owing a refund and '
        'opens its registration', (tester) async {
      final robot = await open(
        tester,
        location: '$base/money/refunds',
        refunds: RefundsDue(
          currency: 'USD',
          total: 45000,
          cancelledAt: DateTime.utc(2027, 3, 1, 18),
          rows: const [
            RefundDueRow(
              registrationId: 'r1',
              groupId: 'g1',
              groupName: 'Patels',
              registrationStatus: 'cancelled',
              cancelReason: 'eventCancelled',
              refundDue: 30000,
              request: RefundRequest(
                amount: 30000,
                suggested: RefundSuggestion.full,
              ),
            ),
            RefundDueRow(
              registrationId: 'r2',
              groupId: 'g2',
              groupName: 'Shahs',
              registrationStatus: 'submitted',
              refundDue: 15000,
            ),
          ],
        ),
      );
      expect(find.text('\$450 to refund'), findsOneWidget);
      expect(find.textContaining('The event was cancelled on'), findsOneWidget);
      expect(
        find.text(
          'Event cancelled · Refund request: \$300 (a full refund, as the '
          'organizer cancelled)',
        ),
        findsOneWidget,
      );
      expect(find.text('Paid more than the fee'), findsOneWidget);
      await robot.tap(const Key('money.refunds.row.r1'));
      await robot.finishTransition();
      await robot.expectFound(const Key('$m.refundDue.open'));
      await robot.finish();
    });

    testWidgets('the Owner cancels the event, confirming, then sees the '
        'Refund due list', (tester) async {
      final robot = await open(tester, as: 'owner', location: '$base/hub');
      harness.calls.cancelEventResult = (cancelled: 12, refundsDue: 7);
      await robot.tap(const Key('event.action.cancel'));
      expect(find.text('Cancel this event?'), findsOneWidget);
      await tester.tap(find.text('Cancel the event'));
      await robot.finishTransition();
      expect(harness.calls.eventsCancelled, [RolesHarness.eventId]);
      expect(
        find.text(
          'Event cancelled. 12 registrations cancelled; 7 have a refund due.',
        ),
        findsOneWidget,
      );
      await robot.expectFound(const Key('money.refunds.body'));
      await robot.finish();
    });

    testWidgets('only the Owner sees Cancel event', (tester) async {
      final robot = await open(tester, location: '$base/hub');
      robot.expectHidden(const Key('event.action.cancel'));
      await robot.finish();
    });
  });
}
