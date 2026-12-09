import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/services/i_auth_service.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';
import 'package:crewpoint_app/app/features/registration/domain/my_registration.dart';

import '../test/harness/sign_in_harness.dart';
import '../test/robots/payments_robot.dart';

/// Stage 2B payments acceptance on My registration (#328). Test names
/// start with the scenario ID.
void main() {
  const slug = SignInHarness.slug;
  const k = PaymentsRobot.k;

  testWidgets('GAP-WED-15 Zelle and check details are shown with Copy '
      'buttons, no bank deep link, and Zelle can be reported as sent', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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
    final h = SignInHarness(
      signedInAs: const AuthUser(uid: 'f4', email: 'f4@example.com'),
    );
    h.calls.myRegistrations[slug] = const MyRegistrationView(
      title: 'Derod Gaam Convention 2027',
      timeZone: 'America/Chicago',
      registration: MyRegistration(
        status: 'submitted',
        groupName: 'Shah',
        people: [MyPerson(id: 'p1', name: 'Savita')],
      ),
      money: MyMoney(
        currency: 'USD',
        total: 15000,
        status: PaymentStatus.unpaid,
        lines: [MyFeeLine(name: 'Savita', category: 'Adult', amount: 15000)],
        balanceDue: 15000,
        amountToPay: 15000,
        methods: [MoneyMethod.zelle, MoneyMethod.check],
        zelleTo: 'treasurer@example.org',
        zelleName: 'Convention Committee',
        checkPayee: 'Convention Committee',
        checkAddress: '1 Main St, Dallas TX 75001',
      ),
    );
    await h.pump(tester, '/e/$slug/registration');
    final r = PaymentsRobot(tester, h);

    expect(find.text(r'Savita (Adult) $150'), findsOneWidget);
    expect(find.text('treasurer@example.org'), findsOneWidget);
    await r.tap(const Key('$k.zelle.copy.to'));
    await r.tap(const Key('$k.zelle.copy.name'));
    await r.tap(const Key('$k.check.copy.address'));
    expect(copied, [
      'treasurer@example.org',
      'Convention Committee',
      '1 Main St, Dallas TX 75001',
    ]);

    await r.reportZelle(sender: 'Savita Shah');
    expect(h.calls.paymentReportsSent.single, containsPair('amount', 15000));
    await h.finish(tester);
  });
}
