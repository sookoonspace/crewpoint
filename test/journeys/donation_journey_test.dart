import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/services/i_auth_service.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';
import 'package:crewpoint_app/app/features/registration/domain/my_registration.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_form.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';

import '../harness/sign_in_harness.dart';
import '../robots/payments_robot.dart';
import '../robots/registration_robot.dart';

/// #331 (Spec #321 Req 27, 28, 29, 29a, 29b; L4, L13): the optional
/// Donation step before Review, Review's "Fee · Donation · Total" with the
/// never pre-ticked box to help with processing fees, and changing the
/// donation from My registration. The server side is in
/// `functions/test/money/donation.test.ts`.
void main() {
  const slug = SignInHarness.slug;
  const k = RegistrationRobot.k;

  /// One adult at $300; card Ready; a donation box with suggestions.
  RegistrationFormSpec form({
    bool donation = true,
    bool help = true,
    List<MoneyMethod> methods = const [MoneyMethod.card, MoneyMethod.zelle],
  }) => RegistrationFormSpec(
    slug: slug,
    title: 'Convention 2027',
    timeZone: 'America/Chicago',
    startDate: DateTime.utc(2027, 7, 16),
    blocks: const {RegistrationBlock.people},
    categories: const [EventCategory(id: 'adult', name: 'Adult', minAge: 18)],
    money: FormMoney(
      currency: 'USD',
      prices: const MoneySettings(byCategory: {'adult': 30000}),
      methods: methods,
      processingHelp: help,
      donation: DonationBox(
        on: donation,
        heading: const LocalText('Help the convention', gu: 'સંમેલનને મદદ કરો'),
        note: const LocalText('Every gift goes to the convention costs.'),
        suggested: const [2500, 5100, 10100, 25100],
      ),
    ),
  );

  Future<(SignInHarness, RegistrationRobot)> open(
    WidgetTester tester, {
    RegistrationFormSpec? spec,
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
    h.calls.registrationForms[slug] = spec ?? form();
    await h.pump(tester, '/e/$slug/register', dark: dark, locale: locale);
    return (h, RegistrationRobot(tester, h));
  }

  /// Fills People and moves to the Donation step.
  Future<void> toDonation(RegistrationRobot r) async {
    await r.name(0, 'Asha Patel');
    await r.birthDate(0, '03/01/1980');
    await r.next();
  }

  bool chosen(WidgetTester tester, Key key) =>
      tester
          .getSemantics(find.byKey(key))
          .flagsCollection
          .isSelected
          .toBoolOrNull() ??
      false;

  group('the Donation step (Req 27)', () {
    testWidgets('comes before Review with the heading, note and suggested '
        'amounts, nothing pre-selected', (tester) async {
      final (h, r) = await toDonationStep(tester, open, toDonation);
      expect(find.text('Help the convention'), findsOneWidget);
      expect(
        find.text('Every gift goes to the convention costs.'),
        findsOneWidget,
      );
      for (final (cents, text) in [
        (2500, r'$25'),
        (5100, r'$51'),
        (10100, r'$101'),
        (25100, r'$251'),
      ]) {
        expect(find.text(text), findsOneWidget);
        expect(chosen(tester, Key('$k.donation.amount.$cents')), isFalse);
      }
      expect(chosen(tester, const Key('$k.donation.other')), isFalse);
      expect(chosen(tester, const Key('$k.donation.none')), isFalse);
      // Moving on without choosing gives nothing.
      await r.next();
      expect(find.text(r'Fee $300 · Donation $0 · Total $300'), findsOneWidget);
      await r.submit();
      expect(h.calls.submissions.single, isNot(contains('donation')));
      await h.finish(tester);
    });

    testWidgets('a suggested amount shows on Review and is sent as pledged', (
      tester,
    ) async {
      final (h, r) = await toDonationStep(tester, open, toDonation);
      await r.donate(5100);
      expect(chosen(tester, const Key('$k.donation.amount.5100')), isTrue);
      await r.next();
      expect(
        find.text(r'Fee $300 · Donation $51 · Total $351'),
        findsOneWidget,
      );
      await r.submit();
      expect(h.calls.submissions.single['donation'], {'pledged': 5100});
      await h.finish(tester);
    });

    testWidgets('"Other amount" needs an amount above \$0 before Submit', (
      tester,
    ) async {
      final (h, r) = await toDonationStep(tester, open, toDonation);
      await r.tap(const Key('$k.donation.other'));
      await r.next();
      await r.submit();
      // Back on the Donation step with the field marked.
      expect(h.calls.submissions, isEmpty);
      expect(
        find.text('Enter an amount above zero, such as 150 or 150.50.'),
        findsOneWidget,
      );
      await r.type(const Key('$k.donation.other.amount'), '33.50');
      await r.next();
      expect(
        find.text(r'Fee $300 · Donation $33.50 · Total $333.50'),
        findsOneWidget,
      );
      await r.submit();
      expect(h.calls.submissions.single['donation'], {'pledged': 3350});
      await h.finish(tester);
    });

    testWidgets('"No, thank you" sends nothing; drafts keep the choice', (
      tester,
    ) async {
      final (h, r) = await toDonationStep(tester, open, toDonation);
      await r.donate(10100);
      final saved = h.drafts.drafts.values.last['draft']! as Map;
      expect(saved['donation'], 10100);
      await r.noDonation();
      expect(chosen(tester, const Key('$k.donation.none')), isTrue);
      await r.next();
      await r.submit();
      expect(h.calls.submissions.single, isNot(contains('donation')));
      await h.finish(tester);
    });

    testWidgets('no donation box, no Donation step', (tester) async {
      final (h, r) = await open(tester, spec: form(donation: false));
      await toDonation(r);
      expect(find.byKey(const Key('$k.review.fee')), findsOneWidget);
      expect(find.byKey(const Key('$k.donation.other')), findsNothing);
      await h.finish(tester);
    });
  });

  group('help with processing fees on Review (Req 28)', () {
    testWidgets('never pre-ticked; ticked, it adds a donation line worked '
        'out on the total, and the fee stays the same', (tester) async {
      final (h, r) = await toDonationStep(tester, open, toDonation);
      await r.donate(5100);
      await r.next();
      expect(
        tester
            .widget<Checkbox>(find.byKey(const Key('$k.review.processingHelp')))
            .value,
        isFalse,
      );
      expect(
        find.text(r'Add $10.80 to help cover processing fees'),
        findsOneWidget,
      );
      await r.helpWithProcessingFees();
      expect(
        find.text(r'Fee $300 · Donation $61.80 · Total $361.80'),
        findsOneWidget,
      );
      await r.submit();
      expect(h.calls.submissions.single['donation'], {
        'pledged': 5100,
        'processingHelp': true,
      });
      await h.finish(tester);
    });

    testWidgets('not offered without cards, or with the switch off', (
      tester,
    ) async {
      for (final spec in [
        form(methods: const [MoneyMethod.zelle]),
        form(help: false),
      ]) {
        final (h, r) = await open(tester, spec: spec);
        await toDonation(r);
        await r.next();
        expect(find.byKey(const Key('$k.review.totals')), findsOneWidget);
        expect(find.byKey(const Key('$k.review.processingHelp')), findsNothing);
        await h.finish(tester);
      }
    });
  });

  testWidgets('a family registers with a donation and pays by card', (
    tester,
  ) async {
    final (h, r) = await toDonationStep(tester, open, toDonation);
    h.calls.nextSubmitResult = const SubmitResult(
      registrationId: 'r1',
      status: 'submitted',
      amountToPay: 35100,
    );
    await r.donate(5100);
    await r.next();
    await r.submit();
    expect(h.calls.submissions.single['donation'], {'pledged': 5100});
    // One payment covers the fee and the donation.
    expect(find.text(r'Pay $351 now'), findsOneWidget);
    await h.tap(tester, const Key('registration.form.result.card.pay'));
    expect(h.calls.checkouts, ['$slug:due:app']);
    expect(h.payments.opened, hasLength(1));
    await h.finish(tester);
  });

  group('My registration (Req 29, 29a, 29b, 48)', () {
    MyMoney family({
      int paid = 0,
      int pledged = 5100,
      int received = 0,
      int help = 0,
    }) {
      final balance = 30000 - paid;
      return MyMoney(
        currency: 'USD',
        total: 30000,
        status: paid >= 30000 ? PaymentStatus.paid : PaymentStatus.unpaid,
        lines: const [
          MyFeeLine(name: 'Asha', category: 'Adult', amount: 30000),
        ],
        paid: paid,
        donationPledged: pledged,
        donationReceived: received,
        donationProcessingHelp: help,
        balanceDue: balance,
        amountToPay: balance + pledged - received,
        methods: const [MoneyMethod.card],
        cardOffered: true,
        processingHelp: true,
        donationBox: const DonationBox(
          on: true,
          heading: LocalText('Help the convention'),
          suggested: [2500, 5100],
        ),
      );
    }

    MyRegistrationView view(MyMoney money) => MyRegistrationView(
      title: 'Convention 2027',
      timeZone: 'America/Chicago',
      registration: const MyRegistration(
        status: 'submitted',
        groupName: 'Patels',
        people: [MyPerson(id: 'p1', name: 'Asha')],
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

    const p = PaymentsRobot.k;

    testWidgets('the donation and help with processing fees are lines of '
        'their own, apart from the fee', (tester) async {
      final (h, _) = await openMine(
        tester,
        family(pledged: 6180, help: 1080, received: 1000, paid: 10000),
      );
      expect(find.byKey(const Key('$p.donation')), findsOneWidget);
      expect(find.text(r'$51'), findsOneWidget);
      expect(find.text(r'$10 received'), findsOneWidget);
      expect(find.byKey(const Key('$p.processingHelp')), findsOneWidget);
      expect(find.text('Help with processing fees'), findsOneWidget);
      expect(find.text(r'$10.80'), findsOneWidget);
      expect(find.byKey(const Key('$p.donationNotSent')), findsNothing);
      await h.finish(tester);
    });

    testWidgets('fee paid, donation not: Paid with "Donation not yet sent" '
        'and Pay', (tester) async {
      final (h, _) = await openMine(tester, family(paid: 30000));
      expect(find.byKey(const Key('$p.balance.paid')), findsOneWidget);
      expect(find.text(r'Donation not yet sent: $51'), findsOneWidget);
      expect(find.text(r'Pay $51 now'), findsOneWidget);
      await h.finish(tester);
    });

    testWidgets('Change donation sends what is still to give, with help '
        'never pre-ticked', (tester) async {
      final (h, r) = await openMine(tester, family());
      h.calls.viewAfterDonation[slug] = view(family(pledged: 2500));
      await r.tap(const Key('$p.donation.change'));
      expect(
        tester
            .widget<Checkbox>(
              find.byKey(const Key('$p.donation.sheet.processingHelp')),
            )
            .value,
        isFalse,
      );
      await r.tap(const Key('$p.donation.sheet.amount.2500'));
      await r.tap(const Key('$p.donation.sheet.processingHelp'));
      await r.tap(const Key('$p.donation.sheet.save'));
      expect(h.calls.donations, ['$slug:2500:help']);
      expect(find.text('Donation updated.'), findsOneWidget);
      expect(
        h.calls.calls.where((c) => c == 'getMyRegistration:$slug').length,
        greaterThan(1),
      );
      await h.finish(tester);
    });

    testWidgets('"No, thank you" removes it; a payment finishing refuses', (
      tester,
    ) async {
      final (h, r) = await openMine(tester, family());
      h.calls.donationRefusal = 'paymentProcessing';
      await r.changeDonation(none: true);
      expect(
        find.text('A payment is still finishing. Try again in a few minutes.'),
        findsOneWidget,
      );
      await r.tap(const Key('$p.donation.sheet.save'));
      expect(h.calls.donations, ['$slug:0']);
      await h.finish(tester);
    });

    testWidgets('offline, nothing is sent', (tester) async {
      final (h, r) = await openMine(tester, family());
      h.connectivity.online = false;
      await r.changeDonation(amount: 2500);
      expect(
        find.text("You're offline. Changing a donation needs a connection."),
        findsOneWidget,
      );
      expect(h.calls.donations, isEmpty);
      await h.finish(tester);
    });

    testWidgets('no donation box, no change button', (tester) async {
      final (h, _) = await openMine(
        tester,
        const MyMoney(
          currency: 'USD',
          total: 30000,
          balanceDue: 30000,
          amountToPay: 30000,
          status: PaymentStatus.unpaid,
        ),
      );
      expect(find.byKey(const Key('$p.donation.change')), findsNothing);
      await h.finish(tester);
    });

    for (final locale in [null, const Locale('gu')]) {
      testWidgets('Req 53: fits 320 px at 200% text in dark mode, 48 px '
          'targets (${locale?.languageCode ?? 'en'})', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final (h, r) = await openMine(
          tester,
          family(paid: 30000, pledged: 6180, help: 1080),
          size: const Size(320, 6000),
          dark: true,
          locale: locale,
        );
        expect(tester.takeException(), isNull);
        expect(
          find.text(
            locale == null
                ? r'Donation not yet sent: $61.80'
                : r'દાન હજી મોકલ્યું નથી: $61.80',
          ),
          findsOneWidget,
        );
        final change = tester.getSize(
          find.byKey(const Key('$p.donation.change')),
        );
        expect(change.height, greaterThanOrEqualTo(48));
        await r.tap(const Key('$p.donation.change'));
        expect(tester.takeException(), isNull);
        final chip = tester.getSize(
          find.byKey(const Key('$p.donation.sheet.amount.2500')),
        );
        expect(chip.height, greaterThanOrEqualTo(48));
        await h.finish(tester);
      });
    }
  });

  for (final locale in [null, const Locale('gu')]) {
    testWidgets('Req 53: the Donation step and Review fit 320 px at 200% '
        'text in dark mode (${locale?.languageCode ?? 'en'})', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (h, r) = await open(
        tester,
        size: const Size(320, 6000),
        dark: true,
        locale: locale,
      );
      await r.name(0, 'Asha Patel');
      // The date picker is driven in English only, as other journeys do.
      if (locale == null) await r.birthDate(0, '03/01/1980');
      await r.next();
      expect(tester.takeException(), isNull);
      expect(
        find.text(locale == null ? 'Help the convention' : 'સંમેલનને મદદ કરો'),
        findsWidgets,
      );
      expect(
        find.text(locale == null ? 'No, thank you' : 'ના, આભાર'),
        findsOneWidget,
      );
      await r.donate(5100);
      await r.next();
      expect(tester.takeException(), isNull);
      if (locale == null) {
        final box = tester.getSize(
          find.byKey(const Key('$k.review.processingHelp')),
        );
        expect(box.height, greaterThanOrEqualTo(48));
      }
      await h.finish(tester);
    });
  }
}

/// Opens the form and fills People, landing on the Donation step.
Future<(SignInHarness, RegistrationRobot)> toDonationStep(
  WidgetTester tester,
  Future<(SignInHarness, RegistrationRobot)> Function(WidgetTester) open,
  Future<void> Function(RegistrationRobot) fill,
) async {
  final (h, r) = await open(tester);
  await fill(r);
  return (h, r);
}
