import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/money/domain/group_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';
import 'package:crewpoint_app/app/features/registration/domain/committee.dart';

import '../harness/fake_qr.dart';
import '../harness/roles_harness.dart';
import '../robots/money_robot.dart';

/// #327 (Spec #321 Req 2, 9, 10, 22, 46, 48; C-04): Finance's Money
/// section on a group's registration page, the Registration summary's money
/// line, and People's payment status and filter. Only money.read sees any
/// of it; the registration desk sees no amounts. The server side is in
/// `functions/test/money/finance.test.ts`.
void main() {
  late RolesHarness harness;
  const e = 'events/${RolesHarness.eventId}';
  const base = '/dashboard/event/${RolesHarness.eventId}';
  const m = 'registration.money';

  /// The Patels: two adults at $150 and a child free, $100 paid.
  GroupMoney money({
    int paid = 10000,
    PaymentStatus status = PaymentStatus.partlyPaid,
    int? atNewPrices,
  }) => GroupMoney(
    registrationId: 'r1',
    currency: 'USD',
    total: 30000,
    status: status,
    lines: const [
      FeeLineView(personId: 'p1', name: 'Asha Patel', amount: 15000),
      FeeLineView(personId: 'p2', name: 'Ravi Patel', amount: 15000),
      FeeLineView(personId: 'p3', name: 'Riya Patel', amount: 0),
    ],
    paid: paid,
    balanceDue: 30000 - paid,
    amountToPay: 30000 - paid,
    outstanding: 30000 - paid,
    history: [
      MoneyHistoryEntry(
        id: 'x1',
        kind: MoneyEntryKind.payment,
        amount: 10000,
        method: 'check',
        reference: '1043',
        by: 'Olivia',
        at: DateTime.utc(2027, 2, 1, 18),
      ),
    ],
    atNewPrices: atNewPrices,
  );

  const registration = GroupRegistration(
    registrationId: 'r1',
    status: 'submitted',
    contactName: 'Asha Patel',
  );

  /// Opens [location] as [as]: `fin` holds only the Finance preset, `desk`
  /// only `registrations.manage` and `participants.read`.
  Future<MoneyRobot> open(
    WidgetTester tester, {
    required String as,
    required String location,
    Size size = const Size(375, 3000),
    bool dark = false,
    GroupMoney? withMoney,
    bool handAdded = false,
    Locale? locale,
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
      'permissions': ['registrations.manage', 'participants.read'],
    });
    await harness.firestore.doc('$e/groups/g1').set({
      'name': 'Patels',
      'sortName': 'patels',
      'adultUids': <String>[],
      'registrationId': 'r1',
      'registrationStatus': 'submitted',
      'paymentStatus': 'partlyPaid',
    });
    Future<void> person(String id, String name, String? payment) =>
        harness.firestore.doc('$e/participants/$id').set({
          'name': name,
          'sortName': name.toLowerCase(),
          'groupId': 'g1',
          'isChild': false,
          'status': 'active',
          'createdBy': 'owner',
          'registrationId': 'r1',
          'registrationStatus': 'submitted',
          'paymentStatus': ?payment,
        });
    await person('p1', 'Asha Patel', 'partlyPaid');
    await person('p2', 'Ravi Patel', 'partlyPaid');
    if (!handAdded) harness.calls.groupRegistrations['g1'] = registration;
    harness.calls.groupMoney['g1'] = withMoney ?? money();
    harness.calls.summaries[RolesHarness.eventId] = const RegistrationSummary(
      byStatus: {'submitted': (groups: 9, people: 30)},
      money: RegistrationMoneyLine(
        currency: 'USD',
        billed: 255000,
        paid: 165000,
        pending: 30000,
        outstanding: 60000,
      ),
    );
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

  group('the Money section (Req 46)', () {
    testWidgets('C-04 a Finance-only member records cash: the breakdown, '
        'history and status follow, with no registration actions', (
      tester,
    ) async {
      final robot = await open(
        tester,
        as: 'fin',
        location: '$base/people/registration/g1',
      );
      await robot.expectFound(const Key('$m.section'));
      await robot.expectFound(const Key('$m.status.partlyPaid'));
      expect(find.text('Partly paid'), findsOneWidget);
      await robot.expectFound(const Key('$m.line.p1'));
      await robot.expectTextFound(r'$300');
      await robot.expectFound(const Key('$m.entry.x1'));
      expect(find.textContaining('Ref. 1043'), findsOneWidget);
      // Finance sees no registration actions (Req 46).
      for (final action in ['approve', 'waitlist', 'resend', 'cancel']) {
        robot.expectHidden(Key('registration.group.$action'));
      }

      await robot.recordPayment('200', reference: 'Desk receipt 7');
      final sent = harness.calls.moneyActions.single;
      expect(sent['action'], 'recordPayment');
      expect(sent['registrationId'], 'r1');
      expect(sent['amount'], 20000);
      expect(sent['method'], 'cash');
      expect(sent['reference'], 'Desk receipt 7');
      expect((sent['idempotencyKey']! as String).length, greaterThan(8));
      await robot.expectFound(const Key('$m.status.paid'));
      expect(find.text('Paid'), findsWidgets);
      await robot.finish();
    });

    testWidgets('a check needs its number, and an amount above zero', (
      tester,
    ) async {
      final robot = await open(
        tester,
        as: 'fin',
        location: '$base/people/registration/g1',
      );
      await robot.tap(const Key('$m.record'));
      await robot.finishTransition();
      await robot.tap(const Key('$m.recordSheet.check'));
      await robot.tap(const Key('$m.recordSheet.save'));
      expect(
        find.text('Enter an amount above zero, such as 150 or 150.50.'),
        findsOneWidget,
      );
      expect(find.text('Enter the check number.'), findsOneWidget);
      expect(harness.calls.moneyActions, isEmpty);
      await robot.finish();
    });

    testWidgets('Adjust fee takes an amount off with a reason, and No fee '
        'asks first', (tester) async {
      final robot = await open(
        tester,
        as: 'fin',
        location: '$base/people/registration/g1',
      );
      await robot.adjustFee('50', reason: 'Volunteer discount');
      expect(harness.calls.moneyActions.last, containsPair('amount', -5000));
      expect(
        harness.calls.moneyActions.last,
        containsPair('reason', 'Volunteer discount'),
      );
      await robot.expectFound(const Key('$m.adjustment.0'));

      await robot.toggleNoFee();
      expect(harness.calls.moneyActions.last, containsPair('on', true));
      await robot.expectFound(const Key('$m.status.noFee'));
      await robot.expectFound(const Key('$m.noFeeLine'));
      await robot.finish();
    });

    testWidgets('Apply new prices shows only when the fee would change, '
        'and only to money.refund', (tester) async {
      final robot = await open(
        tester,
        as: 'fin',
        location: '$base/people/registration/g1',
        withMoney: money(atNewPrices: 35000),
      );
      expect(find.text(r"At today's prices the fee would be $350."), findsOne);
      await robot.applyNewPrices();
      expect(harness.calls.moneyActions.last['action'], 'applyNewPrices');
      robot.expectHidden(const Key('$m.applyNewPrices'));
      await robot.finish();
    });

    testWidgets('a refusal says why', (tester) async {
      final robot = await open(
        tester,
        as: 'fin',
        location: '$base/people/registration/g1',
      );
      harness.calls.moneyRefusal = 'wrongStatus';
      await robot.recordPayment('20');
      expect(
        find.text("This registration doesn't owe its fee yet."),
        findsOneWidget,
      );
      await robot.finish();
    });

    testWidgets('the registration desk sees the registration and no money', (
      tester,
    ) async {
      final robot = await open(
        tester,
        as: 'desk',
        location: '$base/people/registration/g1',
      );
      await robot.expectFound(const Key('registration.group.waitlist'));
      // The server leaves money out for the desk; the page also never
      // shows it without money.read.
      robot.expectHidden(const Key('$m.section'));
      expect(find.textContaining(r'$'), findsNothing);
      await robot.finish();
    });

    testWidgets('a group added by hand shows its money to Finance, without '
        'the completion link', (tester) async {
      final robot = await open(
        tester,
        as: 'fin',
        location: '$base/people/registration/g1',
        handAdded: true,
      );
      await robot.expectFound(const Key('$m.section'));
      robot.expectHidden(const Key('registration.group.sendLink'));
      await robot.finish();
    });

    for (final locale in [null, const Locale('gu')]) {
      for (final location in [
        '$base/people/registration/g1',
        '$base/registration',
        '$base/people',
      ]) {
        testWidgets('Req 71: $location fits a 320 px phone at 200% text in '
            'dark mode (${locale?.languageCode ?? 'en'})', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final robot = await open(
            tester,
            as: 'fin',
            location: location,
            size: const Size(320, 6000),
            dark: true,
            locale: locale,
          );
          expect(tester.takeException(), isNull);
          await robot.finish();
        });
      }
    }
  });

  group('the Registration summary (Req 64)', () {
    testWidgets('Finance sees the money line, which opens the Money screen, '
        'and none of the desk\'s lists', (tester) async {
      final robot = await open(
        tester,
        as: 'fin',
        location: '$base/registration',
      );
      expect(
        find.text(
          r'$2,550 billed · $1,650 paid · $300 pending · $600 outstanding',
        ),
        findsOneWidget,
      );
      robot.expectHidden(const Key('registration.summary.remind'));
      robot.expectHidden(const Key('registration.summary.waitlist'));
      await robot.tap(const Key('registration.summary.money'));
      await robot.finishTransition();
      await robot.expectFound(const Key('money.screen.body'));
      await robot.finish();
    });

    testWidgets('the registration desk sees no money line', (tester) async {
      final robot = await open(
        tester,
        as: 'desk',
        location: '$base/registration',
      );
      robot.expectHidden(const Key('registration.summary.money'));
      await robot.expectFound(const Key('registration.summary.remind'));
      await robot.finish();
    });
  });

  group('People (Req 2, 46)', () {
    testWidgets('rows show the payment status with an icon to Finance, and '
        'the Payment filter lists one status', (tester) async {
      final robot = await open(tester, as: 'fin', location: '$base/people');
      expect(
        find.byKey(const Key('people.tile.p1.payment.partlyPaid')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('people.tile.p1')),
          matching: find.textContaining('Partly paid'),
        ),
        findsOneWidget,
      );
      await robot.tap(const Key('people.roster.paymentFilter'));
      await robot.tap(const Key('people.roster.payment.paid'));
      await robot.expectFound(const Key('people.roster.paymentChip'));
      expect(find.byKey(const Key('people.tile.p1')), findsNothing);
      await robot.tap(const Key('people.roster.paymentChip.clear'));
      await robot.expectFound(const Key('people.tile.p1'));
      await robot.finish();
    });

    testWidgets('the registration desk sees no payment status or filter', (
      tester,
    ) async {
      final robot = await open(tester, as: 'desk', location: '$base/people');
      robot.expectHidden(const Key('people.tile.p1.payment.partlyPaid'));
      robot.expectHidden(const Key('people.roster.paymentFilter'));
      expect(find.textContaining('Partly paid'), findsNothing);
      await robot.finish();
    });
  });
}
