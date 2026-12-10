import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/services/i_auth_service.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/registration/domain/my_registration.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_form.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';
import 'package:crewpoint_app/app/features/registration/presentation/my_registration_screen.dart';

import '../harness/sign_in_harness.dart';
import '../robots/payments_robot.dart';
import '../robots/registration_robot.dart';

/// #330 (Spec #321 Req 16, 16a, 17, 19; L9, L11): paying by card from My
/// registration and from the result after Submit, through Stripe's page
/// opened by `IPaymentService` (faked). The server side is in
/// `functions/test/money/checkout.test.ts`.
void main() {
  const slug = SignInHarness.slug;
  const k = '${PaymentsRobot.k}.card';

  /// The Patels owe $300 (two adults at $150); card is Ready, part
  /// payments from $50.
  MyMoney family({
    int paid = 0,
    bool cardReady = true,
    bool parts = true,
    OpenCheckout? checkout,
    List<MyPayment> payments = const [],
  }) => MyMoney(
    currency: 'USD',
    total: 30000,
    status: paid >= 30000
        ? PaymentStatus.paid
        : paid > 0
        ? PaymentStatus.partlyPaid
        : PaymentStatus.unpaid,
    lines: const [
      MyFeeLine(name: 'Amit', category: 'Adult', amount: 15000),
      MyFeeLine(name: 'Asha', category: 'Adult', amount: 15000),
    ],
    paid: paid,
    balanceDue: 30000 - paid,
    amountToPay: 30000 - paid,
    payments: payments,
    methods: [if (cardReady) MoneyMethod.card, MoneyMethod.zelle],
    zelleTo: 'pay@example.org',
    cardOffered: true,
    partPayments: parts,
    partMinimum: 5000,
    checkout: checkout,
  );

  MyRegistrationView view(MyMoney money) => MyRegistrationView(
    title: 'Convention 2027',
    timeZone: 'America/Chicago',
    registration: const MyRegistration(
      status: 'submitted',
      groupName: 'Patels',
      people: [
        MyPerson(id: 'p1', name: 'Amit'),
        MyPerson(id: 'p2', name: 'Asha'),
      ],
    ),
    money: money,
  );

  Future<(SignInHarness, PaymentsRobot)> openMine(
    WidgetTester tester,
    MyMoney money, {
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
    h.calls.myRegistrations[slug] = view(money);
    await h.pump(tester, '/e/$slug/registration', dark: dark, locale: locale);
    return (h, PaymentsRobot(tester, h));
  }

  /// Stripe confirmed: the server now says [money], and the app comes back
  /// to the foreground.
  Future<void> stripeConfirms(
    WidgetTester tester,
    SignInHarness h,
    MyMoney money,
  ) async {
    h.calls.myRegistrations[slug] = view(money);
    h.lifecycle.resume();
    await h.settle(tester);
  }

  int loads(SignInHarness h) =>
      h.calls.calls.where((c) => c == 'getMyRegistration:$slug').length;

  group('Pay by card on My registration (Req 16, 17)', () {
    testWidgets('register and pay by card: Stripe\'s page opens, and once '
        'Stripe confirms the family sees Paid', (tester) async {
      final (h, r) = await openMine(tester, family());
      expect(find.text(r'Pay $300 now'), findsOneWidget);
      await r.tap(const Key('$k.pay'));
      expect(h.calls.checkouts, ['$slug:due:app']);
      expect(h.payments.opened, [Uri.parse('https://checkout.stripe.test/1')]);
      expect(
        find.text('Finish paying on the payment page, then come back here.'),
        findsOneWidget,
      );
      await stripeConfirms(
        tester,
        h,
        family(
          paid: 30000,
          payments: [
            MyPayment(
              id: 'l1',
              refund: false,
              amount: 30000,
              method: 'card',
              at: DateTime.utc(2027, 2, 10),
            ),
          ],
        ),
      );
      expect(
        find.byKey(const Key('${PaymentsRobot.k}.balance.paid')),
        findsOneWidget,
      );
      expect(find.text('Paid'), findsWidgets);
      expect(find.byKey(const Key('$k.pay')), findsNothing);
      await h.finish(tester);
    });

    testWidgets('pay part, then the rest: another amount from the minimum, '
        'then the remainder', (tester) async {
      final (h, r) = await openMine(tester, family());
      await r.tap(const Key('$k.other'));
      await r.type(const Key('$k.other.amount'), '20');
      await r.tap(const Key('$k.other.continue'));
      expect(find.text(r'Pay at least $50.'), findsOneWidget);
      await r.type(const Key('$k.other.amount'), '301');
      await r.tap(const Key('$k.other.continue'));
      expect(
        find.text(r"That's more than $300, the amount to pay."),
        findsOneWidget,
      );
      await r.type(const Key('$k.other.amount'), '100');
      await r.tap(const Key('$k.other.continue'));
      expect(h.calls.checkouts, ['$slug:10000:app']);
      await stripeConfirms(tester, h, family(paid: 10000));
      expect(
        find.byKey(const Key('${PaymentsRobot.k}.balance.partlyPaid')),
        findsOneWidget,
      );
      expect(find.text(r'Pay $200 now'), findsOneWidget);
      await r.tap(const Key('$k.pay'));
      expect(h.calls.checkouts, ['$slug:10000:app', '$slug:due:app']);
      await stripeConfirms(tester, h, family(paid: 30000));
      expect(
        find.byKey(const Key('${PaymentsRobot.k}.balance.paid')),
        findsOneWidget,
      );
      await h.finish(tester);
    });

    testWidgets('without part payments only the whole amount is offered', (
      tester,
    ) async {
      final (h, _) = await openMine(tester, family(parts: false));
      expect(find.byKey(const Key('$k.pay')), findsOneWidget);
      expect(find.byKey(const Key('$k.other')), findsNothing);
      await h.finish(tester);
    });
  });

  group('Pay states (Req 16a)', () {
    testWidgets('offline: Pay says so and nothing is opened or queued', (
      tester,
    ) async {
      final (h, r) = await openMine(tester, family());
      h.connectivity.online = false;
      await r.tap(const Key('$k.pay'));
      expect(
        find.text("You're offline. Payments need a connection."),
        findsOneWidget,
      );
      expect(h.calls.checkouts, isEmpty);
      expect(h.payments.opened, isEmpty);
      await h.finish(tester);
    });

    testWidgets('busy while the page opens: a second tap does nothing', (
      tester,
    ) async {
      final (h, _) = await openMine(tester, family());
      h.payments.hold = Completer<void>();
      await tester.tap(find.byKey(const Key('$k.pay')));
      await h.settle(tester);
      final button = tester.widget<CpButton>(find.byKey(const Key('$k.pay')));
      expect(button.busy, isTrue);
      await tester.tap(find.byKey(const Key('$k.pay')), warnIfMissed: false);
      await h.settle(tester);
      h.payments.hold!.complete();
      await h.settle(tester);
      expect(h.calls.checkouts, hasLength(1));
      expect(h.payments.opened, hasLength(1));
      await h.finish(tester);
    });

    testWidgets('a failure shows why inline, and Try again opens the page', (
      tester,
    ) async {
      final (h, r) = await openMine(tester, family());
      h.calls.checkoutRefusal = 'stripeUnavailable';
      await r.tap(const Key('$k.pay'));
      expect(find.byKey(const Key('$k.error')), findsOneWidget);
      expect(find.text("We couldn't open the payment page."), findsOneWidget);
      expect(h.payments.opened, isEmpty);
      await r.tap(const Key('$k.retry'));
      expect(h.payments.opened, hasLength(1));
      expect(find.byKey(const Key('$k.error')), findsNothing);
      await h.finish(tester);
    });

    testWidgets('the page not opening on the device is a failure too', (
      tester,
    ) async {
      final (h, r) = await openMine(tester, family());
      h.payments.opens = false;
      await r.tap(const Key('$k.pay'));
      expect(find.byKey(const Key('$k.error')), findsOneWidget);
      await h.finish(tester);
    });

    testWidgets("card offered but Stripe not Ready: \"Card payments aren't "
        'available right now", and no Pay', (tester) async {
      final (h, _) = await openMine(tester, family(cardReady: false));
      expect(find.byKey(const Key('$k.unavailable')), findsOneWidget);
      expect(
        find.text("Card payments aren't available right now"),
        findsOneWidget,
      );
      expect(find.byKey(const Key('$k.pay')), findsNothing);
      // Zelle stays.
      expect(
        find.byKey(const Key('${PaymentsRobot.k}.reportZelle')),
        findsOneWidget,
      );
      await h.finish(tester);
    });

    testWidgets('a page open: "Payment processing…", Pay still there, and '
        'after 5 minutes "Still waiting…"', (tester) async {
      final now = DateTime.now().toUtc();
      final (h, _) = await openMine(
        tester,
        family(checkout: OpenCheckout(amount: 30000, openedAt: now)),
      );
      expect(find.byKey(const Key('$k.processing')), findsOneWidget);
      expect(find.text('Payment processing…'), findsOneWidget);
      expect(find.byKey(const Key('$k.stillWaiting')), findsNothing);
      expect(find.byKey(const Key('$k.pay')), findsOneWidget);
      await h.finish(tester);

      final (h2, _) = await openMine(
        tester,
        family(
          checkout: OpenCheckout(
            amount: 30000,
            openedAt: now.subtract(const Duration(minutes: 6)),
          ),
        ),
      );
      expect(
        find.text(
          'Still waiting for confirmation from the card company. '
          "You'll get an email when it's done.",
        ),
        findsOneWidget,
      );
      await h2.finish(tester);
    });

    testWidgets('while a page is open My registration checks again, and '
        'closes the in-app browser once the payment lands', (tester) async {
      final (h, _) = await openMine(
        tester,
        family(
          checkout: OpenCheckout(
            amount: 30000,
            openedAt: DateTime.now().toUtc(),
          ),
        ),
      );
      final before = loads(h);
      h.calls.myRegistrations[slug] = view(family(paid: 30000));
      await tester.pump(checkoutPollEvery);
      await h.settle(tester);
      expect(loads(h), greaterThan(before));
      expect(
        find.byKey(const Key('${PaymentsRobot.k}.balance.paid')),
        findsOneWidget,
      );
      expect(h.payments.closed, 1);
      await h.finish(tester);
    });

    testWidgets('a waitlisted group is not asked to pay', (tester) async {
      tester.view.physicalSize = const Size(400, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = SignInHarness(
        signedInAs: const AuthUser(uid: 'asha', email: 'asha@example.com'),
      );
      h.calls.myRegistrations[slug] = MyRegistrationView(
        title: 'Convention 2027',
        timeZone: 'America/Chicago',
        registration: const MyRegistration(
          status: 'waitlisted',
          groupName: 'Patels',
          people: [MyPerson(id: 'p1', name: 'Amit')],
        ),
        money: family(),
      );
      await h.pump(tester, '/e/$slug/registration');
      expect(find.byKey(const Key(k)), findsNothing);
      await h.finish(tester);
    });

    testWidgets('works at 320 px, 200% text, in dark mode and Gujarati', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (h, r) = await openMine(
        tester,
        family(
          checkout: OpenCheckout(
            amount: 30000,
            openedAt: DateTime.now().toUtc().subtract(
              const Duration(minutes: 6),
            ),
          ),
        ),
        size: const Size(320, 6000),
        dark: true,
        locale: const Locale('gu'),
      );
      expect(tester.takeException(), isNull);
      expect(find.text(r'હમણાં $300 ચૂકવો'), findsOneWidget);
      expect(find.text('ચુકવણી પ્રક્રિયામાં છે…'), findsOneWidget);
      final pay = tester.getSize(find.byKey(const Key('$k.pay')));
      expect(pay.height, greaterThanOrEqualTo(48));
      await r.tap(const Key('$k.other'));
      expect(tester.takeException(), isNull);
      await h.finish(tester);
    });
  });

  group('Pay on the result after Submit (Req 16)', () {
    Future<SignInHarness> submit(
      WidgetTester tester, {
      required List<MoneyMethod> methods,
      int? amountToPay = 30000,
    }) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = SignInHarness(
        signedInAs: const AuthUser(uid: 'asha', email: 'asha@example.com'),
      );
      h.calls.registrationForms[slug] = RegistrationFormSpec(
        slug: slug,
        title: 'Convention 2027',
        timeZone: 'America/Chicago',
        startDate: DateTime.utc(2027, 7, 16),
        blocks: const {RegistrationBlock.people},
        money: FormMoney(
          currency: 'USD',
          prices: MoneySettings.fromMaps(const {
            'prices': {
              'byCategory': {'adult': 15000},
            },
          }, null),
          methods: methods,
          partPayments: true,
          partMinimum: 5000,
        ),
      );
      h.calls.nextSubmitResult = SubmitResult(
        registrationId: 'r1',
        status: 'submitted',
        amountToPay: amountToPay,
      );
      await h.pump(tester, '/e/$slug/register');
      final r = RegistrationRobot(tester, h);
      await r.name(0, 'Asha Patel');
      await r.birthDate(0, '03/01/1980');
      await r.next();
      await r.submit();
      return h;
    }

    testWidgets('card Ready and a fee due: Pay opens Stripe\'s page', (
      tester,
    ) async {
      final h = await submit(tester, methods: [MoneyMethod.card]);
      expect(
        find.byKey(const Key('registration.form.result.submitted')),
        findsOneWidget,
      );
      expect(find.text(r'Pay $300 now'), findsOneWidget);
      await h.tap(tester, const Key('registration.form.result.card.pay'));
      expect(h.calls.checkouts, ['$slug:due:app']);
      expect(h.payments.opened, hasLength(1));
      await h.finish(tester);
    });

    testWidgets('no card, or nothing due: no Pay', (tester) async {
      final h = await submit(tester, methods: [MoneyMethod.zelle]);
      expect(
        find.byKey(const Key('registration.form.result.submitted')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('registration.form.result.card.pay')),
        findsNothing,
      );
      await h.finish(tester);
    });
  });
}
