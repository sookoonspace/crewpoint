import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/money/domain/group_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';
import 'package:crewpoint_app/app/features/registration/domain/committee.dart';
import 'package:crewpoint_app/app/features/registration/domain/my_registration.dart';
import 'package:crewpoint_app/app/core/services/i_auth_service.dart';

import '../harness/fake_qr.dart';
import '../harness/roles_harness.dart';
import '../harness/sign_in_harness.dart';
import '../robots/money_robot.dart';
import '../robots/payments_robot.dart';

/// #328 (Spec #321 Req 20, 21, 45, 46; L10, L32; C-03, C-14, C-15,
/// GAP-WED-15): a family's Payments section on My registration, reporting
/// Zelle or a check, and Finance confirming or rejecting the report on the
/// group's registration page. The server side is in
/// `functions/test/money/reports.test.ts`.
void main() {
  const slug = 'convention-2027';
  const k = PaymentsRobot.k;
  const m = 'registration.money';

  /// The Patels owe $300: Amit and Asha at $150, Riya free.
  MyMoney family({
    int paid = 0,
    int pending = 0,
    List<MyPayment> payments = const [],
    List<PaymentReport> reports = const [],
    PaymentStatus status = PaymentStatus.unpaid,
  }) => MyMoney(
    currency: 'USD',
    total: 30000,
    status: status,
    lines: const [
      MyFeeLine(name: 'Amit', category: 'Adult', amount: 15000),
      MyFeeLine(name: 'Asha', category: 'Adult', amount: 15000),
      MyFeeLine(name: 'Riya', category: 'Child', amount: 0),
    ],
    paid: paid,
    pending: pending,
    balanceDue: 30000 - paid,
    amountToPay: 30000 - paid,
    payments: payments,
    reports: reports,
    methods: const [MoneyMethod.zelle, MoneyMethod.check],
    zelleTo: 'pay@example.org',
    zelleName: 'Convention Committee',
    checkPayee: 'Convention Committee',
    checkAddress: '1 Main St, Dallas TX 75001',
    refundPolicy: RefundPolicy(
      steps: [RefundStep(until: DateTime.utc(2027, 6, 1, 12), percent: 100)],
    ),
  );

  MyRegistrationView view(MyMoney money, {String status = 'submitted'}) =>
      MyRegistrationView(
        title: 'Convention 2027',
        timeZone: 'America/Chicago',
        registration: MyRegistration(
          status: status,
          groupName: 'Patels',
          people: const [
            MyPerson(id: 'p1', name: 'Amit'),
            MyPerson(id: 'p2', name: 'Asha'),
            MyPerson(id: 'p3', name: 'Riya'),
          ],
        ),
        money: money,
      );

  Future<(SignInHarness, PaymentsRobot)> openMine(
    WidgetTester tester,
    MyRegistrationView v, {
    Size size = const Size(400, 3000),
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
    return (h, PaymentsRobot(tester, h));
  }

  group('My registration: Payments (Req 45)', () {
    testWidgets('shows the fee by person, the total, the balance due with its '
        'status, and the refund policy', (tester) async {
      final (h, _) = await openMine(tester, view(family()));
      expect(find.byKey(const Key('$k.section')), findsOneWidget);
      expect(find.text(r'Amit (Adult) $150'), findsOneWidget);
      expect(find.text(r'Riya (Child) $0'), findsOneWidget);
      expect(find.byKey(const Key('$k.balance.unpaid')), findsOneWidget);
      expect(find.text('Unpaid'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('$k.balanceDue'))).data,
        r'$300',
      );
      expect(find.byKey(const Key('$k.none')), findsOneWidget);
      expect(
        find.text('Refunds: 100% until Jun 1, 2027, 0% after that'),
        findsOneWidget,
      );
      await h.finish(tester);
    });

    testWidgets('GAP-WED-15 Zelle and check details come with Copy buttons '
        'and no bank link', (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      final (h, r) = await openMine(tester, view(family()));
      expect(find.text('pay@example.org'), findsOneWidget);
      expect(find.text('Convention Committee'), findsOneWidget);
      expect(
        find.text('Make the check out to Convention Committee and mail it to:'),
        findsOneWidget,
      );
      await r.tap(const Key('$k.zelle.copy.to'));
      await r.tap(const Key('$k.check.copy.address'));
      expect(copied, ['pay@example.org', '1 Main St, Dallas TX 75001']);
      expect(find.text('Copied'), findsOneWidget);
      // Nothing opens a bank or any other app.
      expect(
        h.calls.calls.where((c) => c.startsWith('reportPayment')),
        isEmpty,
      );
      await h.finish(tester);
    });

    testWidgets('C-03 a family reports Zelle: it is sent with the amount, '
        'date and sender, once', (tester) async {
      final (h, r) = await openMine(tester, view(family()));
      await r.reportZelle(sender: 'A Patel');
      final sent = h.calls.paymentReportsSent.single;
      expect(sent['slug'], slug);
      expect(sent['method'], 'zelle');
      expect(sent['amount'], 30000);
      expect(sent['senderName'], 'A Patel');
      expect(sent['sentOn'], matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      expect((sent['idempotencyKey']! as String).length, greaterThan(8));
      expect(
        find.text("Thanks. It shows as Pending until it's confirmed."),
        findsOneWidget,
      );
      // The page loads again, from the server.
      expect(
        h.calls.calls.where((c) => c == 'getMyRegistration:$slug').length,
        greaterThan(1),
      );
      await h.finish(tester);
    });

    testWidgets('the forms refuse \$0, more than 10 times the balance and a '
        'check without its number, beside the field', (tester) async {
      final (h, r) = await openMine(tester, view(family()));
      await r.reportZelle(amount: '0');
      expect(
        find.text('Enter an amount above zero, such as 150 or 150.50.'),
        findsOneWidget,
      );
      await r.type(const Key('$k.sheet.amount'), '3000.01');
      await r.tap(const Key('$k.sheet.send'));
      expect(
        find.text("That's more than 10 times what's due. Check the amount."),
        findsOneWidget,
      );
      expect(h.calls.paymentReportsSent, isEmpty);
      await h.finish(tester);

      final (h2, r2) = await openMine(tester, view(family()));
      await r2.reportCheck();
      expect(find.text('Enter the check number.'), findsOneWidget);
      await r2.type(const Key('$k.sheet.checkNumber'), '1043');
      await r2.tap(const Key('$k.sheet.send'));
      expect(h2.calls.paymentReportsSent.single['checkNumber'], '1043');
      expect(h2.calls.paymentReportsSent.single['method'], 'check');
      await h2.finish(tester);
    });

    testWidgets('offline, a report is never queued', (tester) async {
      final (h, r) = await openMine(tester, view(family()));
      h.connectivity.online = false;
      await r.reportZelle();
      expect(
        find.text("You're offline. Reporting a payment needs a connection."),
        findsOneWidget,
      );
      expect(h.calls.paymentReportsSent, isEmpty);
      await h.finish(tester);
    });

    testWidgets('C-14 payments show Paid, Pending and Rejected with the '
        'reason; pending money is shown apart', (tester) async {
      final (h, _) = await openMine(
        tester,
        view(
          family(
            paid: 10000,
            pending: 5000,
            status: PaymentStatus.partlyPaid,
            payments: [
              MyPayment(
                id: 'l1',
                refund: false,
                amount: 10000,
                method: 'cash',
                at: DateTime.utc(2027, 2, 1, 18),
              ),
            ],
            reports: const [
              PaymentReport(
                id: 'z1',
                method: ReportMethod.zelle,
                amount: 5000,
                sentOn: '2027-02-08',
                status: ReportStatus.pending,
              ),
              PaymentReport(
                id: 'c1',
                method: ReportMethod.check,
                amount: 15000,
                sentOn: '2027-02-02',
                status: ReportStatus.rejected,
                reason: 'Nothing arrived',
              ),
            ],
          ),
        ),
      );
      expect(find.byKey(const Key('$k.balance.partlyPaid')), findsOneWidget);
      expect(find.byKey(const Key('$k.payment.l1')), findsOneWidget);
      expect(find.byKey(const Key('$k.report.z1.pending')), findsOneWidget);
      expect(find.byKey(const Key('$k.report.c1.rejected')), findsOneWidget);
      expect(find.text('Reason: Nothing arrived'), findsOneWidget);
      expect(find.text(r'Pending: $50'), findsOneWidget);
      await h.finish(tester);
    });

    testWidgets('a waitlisted group is not asked to pay', (tester) async {
      final (h, _) = await openMine(
        tester,
        view(family(), status: 'waitlisted'),
      );
      expect(find.byKey(const Key('$k.section')), findsOneWidget);
      expect(find.byKey(const Key('$k.reportZelle')), findsNothing);
      expect(find.byKey(const Key('$k.reportCheck')), findsNothing);
      await h.finish(tester);
    });

    testWidgets('works at 320 px, 200% text, in dark mode and Gujarati', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (h, _) = await openMine(
        tester,
        view(family()),
        size: const Size(320, 6000),
        dark: true,
        locale: const Locale('gu'),
      );
      expect(find.text('ચુકવણીઓ'), findsOneWidget);
      expect(find.text('મેં Zelle થી ચૂકવ્યું'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await h.finish(tester);
    });
  });

  group("Finance decides on a group's registration page (Req 21, 46)", () {
    late RolesHarness harness;
    const e = 'events/${RolesHarness.eventId}';
    const base = '/dashboard/event/${RolesHarness.eventId}';

    GroupMoney money({List<PaymentReport> reports = const []}) => GroupMoney(
      registrationId: 'r1',
      currency: 'USD',
      total: 30000,
      status: PaymentStatus.pending,
      lines: const [
        FeeLineView(personId: 'p1', name: 'Amit', amount: 15000),
        FeeLineView(personId: 'p2', name: 'Asha', amount: 15000),
      ],
      pending: 30000,
      balanceDue: 30000,
      amountToPay: 30000,
      reports: reports,
    );

    const zelle = PaymentReport(
      id: 'z1',
      method: ReportMethod.zelle,
      amount: 30000,
      sentOn: '2027-02-08',
      status: ReportStatus.pending,
      senderName: 'A Patel',
    );

    Future<MoneyRobot> open(WidgetTester tester, {required String as}) async {
      tester.view.physicalSize = const Size(375, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      harness = RolesHarness(
        signedInAs: as,
        initialLocation: '$base/people/registration/g1',
      );
      addTearDown(() async => harness.database.close());
      await harness.seed(
        roles: const {
          'owner': ['owner'],
          'fin': ['finance'],
          'look': ['crewMember'],
        },
      );
      // Reads money without recording payments.
      await harness.firestore.doc('$e/members/look').update({
        'permissions': ['money.read', 'registrations.manage'],
      });
      await harness.firestore.doc('$e/groups/g1').set({
        'name': 'Patels',
        'sortName': 'patels',
        'adultUids': <String>[],
        'registrationId': 'r1',
        'registrationStatus': 'submitted',
      });
      harness.calls.groupRegistrations['g1'] = const GroupRegistration(
        registrationId: 'r1',
        status: 'submitted',
        contactName: 'Asha Patel',
      );
      harness.calls.groupMoney['g1'] = money(reports: const [zelle]);
      await tester.pumpWidget(
        harness.buildApp(
          overrides: [qrRendererProvider.overrideWithValue(FakeQrRenderer())],
        ),
      );
      final robot = MoneyRobot(tester);
      await robot.settle();
      return robot;
    }

    testWidgets('C-03 a family reports Zelle and Finance confirms it: the '
        'group is Paid', (tester) async {
      // The family reports it.
      final (h, r) = await openMine(tester, view(family()));
      await r.reportZelle(sender: 'A Patel');
      expect(h.calls.paymentReportsSent.single['amount'], 30000);
      await h.finish(tester);

      // Finance sees it waiting and confirms it.
      final robot = await open(tester, as: 'fin');
      await robot.expectFound(const Key('$m.reports.section'));
      expect(find.textContaining(r'Zelle $300'), findsOneWidget);
      expect(find.text('From A Patel'), findsOneWidget);
      await robot.confirmReport('z1');
      final sent = harness.calls.moneyActions.single;
      expect(sent['action'], 'confirmPaymentReport');
      expect(sent['reportId'], 'z1');
      expect(sent['amount'], 30000);
      expect(sent['donationPart'], isNull);
      await robot.expectFound(const Key('$m.status.paid'));
      robot.expectHidden(const Key('$m.reports.section'));
      await robot.finish();
    });

    testWidgets('C-15 Finance confirms the amount actually received, part '
        'of it to the donation', (tester) async {
      final robot = await open(tester, as: 'fin');
      await robot.confirmReport('z1', received: '250', donation: '20');
      final sent = harness.calls.moneyActions.single;
      expect(sent['amount'], 25000);
      expect(sent['donationPart'], 2000);
      await robot.expectFound(const Key('$m.status.partlyPaid'));
      await robot.finish();
    });

    testWidgets('a donation part above the amount received is refused', (
      tester,
    ) async {
      final robot = await open(tester, as: 'fin');
      await robot.tap(const Key('$m.reports.z1.confirm'));
      await robot.finishTransition();
      await robot.typeInto(
        const Key('$m.reports.confirmSheet.donation'),
        '400',
      );
      await robot.tap(const Key('$m.reports.confirmSheet.save'));
      expect(
        find.text("Can't be more than the amount received."),
        findsOneWidget,
      );
      expect(harness.calls.moneyActions, isEmpty);
      await robot.finish();
    });

    testWidgets('C-14 Finance rejects with a reason: the group is unpaid '
        'again', (tester) async {
      final robot = await open(tester, as: 'fin');
      await robot.tap(const Key('$m.reports.z1.reject'));
      await robot.finishTransition();
      await robot.tap(const Key('$m.reports.rejectSheet.save'));
      expect(find.text('Enter a reason.'), findsOneWidget);
      await robot.typeInto(
        const Key('$m.reports.rejectSheet.reason'),
        'Nothing arrived in our account',
      );
      await robot.tap(const Key('$m.reports.rejectSheet.save'));
      await robot.finishTransition();
      final sent = harness.calls.moneyActions.single;
      expect(sent['action'], 'rejectPaymentReport');
      expect(sent['reason'], 'Nothing arrived in our account');
      await robot.expectFound(const Key('$m.status.unpaid'));
      await robot.finish();
    });

    testWidgets('someone who reads money but does not record payments sees '
        'the report without Confirm or Reject', (tester) async {
      final robot = await open(tester, as: 'look');
      await robot.expectFound(const Key('$m.reports.z1'));
      robot.expectHidden(const Key('$m.reports.z1.confirm'));
      robot.expectHidden(const Key('$m.reports.z1.reject'));
      await robot.finish();
    });
  });
}
