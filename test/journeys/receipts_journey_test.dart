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
import '../harness/recording_file_exporter.dart';
import '../harness/roles_harness.dart';
import '../harness/sign_in_harness.dart';
import '../robots/money_robot.dart';
import '../robots/payments_robot.dart';

/// #332 (Spec #321 Req 37, 45; C-07): Download receipt under each payment
/// on My registration, and in Finance's money history. The receipt itself
/// (numbering, PDF, email) is tested on the server in
/// `functions/test/money/receipts.test.ts` and `receiptHtml.test.ts`.
void main() {
  const slug = SignInHarness.slug;
  const k = PaymentsRobot.k;

  MyRegistrationView view(List<MyPayment> payments) => MyRegistrationView(
    title: 'Convention 2027',
    timeZone: 'America/Chicago',
    registration: const MyRegistration(
      status: 'submitted',
      groupName: 'Patels',
      people: [MyPerson(id: 'p1', name: 'Asha')],
    ),
    money: MyMoney(
      currency: 'USD',
      total: 30000,
      status: PaymentStatus.partlyPaid,
      lines: const [MyFeeLine(name: 'Asha', category: 'Adult', amount: 30000)],
      paid: 10000,
      balanceDue: 20000,
      amountToPay: 20000,
      payments: payments,
    ),
  );

  final paid = MyPayment(
    id: 'e1',
    refund: false,
    amount: 10000,
    method: 'check',
    at: DateTime.utc(2027, 2, 10, 18),
    receiptNumber: 'DGC-2027-0042',
  );

  Future<(SignInHarness, PaymentsRobot)> openMine(
    WidgetTester tester,
    List<MyPayment> payments, {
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
    h.calls.myRegistrations[slug] = view(payments);
    await h.pump(tester, '/e/$slug/registration', dark: dark, locale: locale);
    return (h, PaymentsRobot(tester, h));
  }

  group('My registration (Req 37, 45)', () {
    testWidgets('C-07 Download receipt saves the numbered PDF from the '
        'server', (tester) async {
      final (h, r) = await openMine(tester, [paid]);
      expect(find.text('Download receipt DGC-2027-0042'), findsOneWidget);
      await r.downloadReceipt('DGC-2027-0042');
      expect(h.calls.receiptsAsked, ['$slug:DGC-2027-0042']);
      final saved = h.files.lastShare!;
      expect(saved.filename, 'DGC-2027-0042.pdf');
      expect(saved.mimeType, 'application/pdf');
      expect(String.fromCharCodes(saved.bytes), contains('DGC-2027-0042'));
      await h.finish(tester);
    });

    testWidgets('a payment from before receipts has no button', (tester) async {
      final (h, _) = await openMine(tester, [
        const MyPayment(id: 'e0', refund: false, amount: 500, method: 'cash'),
      ]);
      expect(find.byKey(const Key('$k.payment.e0')), findsOneWidget);
      expect(find.textContaining('Download receipt'), findsNothing);
      await h.finish(tester);
    });

    testWidgets('offline it says so and asks nothing; a failure says so with '
        'the button to try again', (tester) async {
      final (h, r) = await openMine(tester, [paid]);
      h.connectivity.online = false;
      await r.downloadReceipt('DGC-2027-0042');
      expect(
        find.text('You\'re offline. Downloading a receipt needs a connection.'),
        findsOneWidget,
      );
      expect(h.calls.receiptsAsked, isEmpty);

      h.connectivity.online = true;
      h.calls.receiptRefusal = 'notFound';
      await r.downloadReceipt('DGC-2027-0042');
      expect(
        find.byKey(const Key('$k.receipt.DGC-2027-0042.error')),
        findsOneWidget,
      );
      expect(
        find.text('Couldn\'t get the receipt. Try again.'),
        findsOneWidget,
      );
      expect(h.files.calls, isEmpty);

      await r.downloadReceipt('DGC-2027-0042');
      expect(h.files.calls, hasLength(1));
      expect(
        find.byKey(const Key('$k.receipt.DGC-2027-0042.error')),
        findsNothing,
      );
      await h.finish(tester);
    });

    testWidgets('works at 320 px, 200% text, in dark mode and Gujarati', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (h, _) = await openMine(
        tester,
        [paid],
        size: const Size(320, 6000),
        dark: true,
        locale: const Locale('gu'),
      );
      expect(find.text('રસીદ DGC-2027-0042 ડાઉનલોડ કરો'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final button = tester.getSize(
        find.byKey(const Key('$k.receipt.DGC-2027-0042')),
      );
      expect(button.height, greaterThanOrEqualTo(48));
      await h.finish(tester);
    });
  });

  testWidgets("Finance downloads a receipt from the group's money history "
      '(Req 46)', (tester) async {
    tester.view.physicalSize = const Size(375, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const e = 'events/${RolesHarness.eventId}';
    final harness = RolesHarness(
      signedInAs: 'fin',
      initialLocation:
          '/dashboard/event/${RolesHarness.eventId}/people/registration/g1',
    );
    addTearDown(() async => harness.database.close());
    await harness.seed(
      roles: const {
        'owner': ['owner'],
        'fin': ['finance'],
      },
    );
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
    harness.calls.groupMoney['g1'] = GroupMoney(
      registrationId: 'r1',
      currency: 'USD',
      total: 30000,
      status: PaymentStatus.partlyPaid,
      paid: 10000,
      balanceDue: 20000,
      amountToPay: 20000,
      history: [
        MoneyHistoryEntry(
          id: 'e1',
          kind: MoneyEntryKind.payment,
          amount: 10000,
          method: 'check',
          reference: '1043',
          by: 'FIN',
          at: DateTime.utc(2027, 2, 10),
          receiptNumber: 'DGC-2027-0042',
        ),
      ],
    );
    final files = RecordingFileExporter();
    await tester.pumpWidget(
      harness.buildApp(
        overrides: [
          qrRendererProvider.overrideWithValue(FakeQrRenderer()),
          fileExporterProvider.overrideWithValue(files),
        ],
      ),
    );
    final robot = MoneyRobot(tester);
    await robot.settle();
    const key = Key('registration.money.receipt.DGC-2027-0042');
    await tester.ensureVisible(find.byKey(key));
    await tester.tap(find.byKey(key));
    await robot.settle();
    expect(harness.calls.receiptsAsked, [
      '${RolesHarness.eventId}:DGC-2027-0042',
    ]);
    expect(files.lastShare!.filename, 'DGC-2027-0042.pdf');
    await robot.finish();
  });
}
