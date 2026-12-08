import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/services/i_auth_service.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_form.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';

import '../harness/sign_in_harness.dart';
import '../robots/registration_robot.dart';

/// #326 (Spec #321 Req 13; L27): the form shows "Fee so far" as people are
/// added, worked out on the device from the same rules as the server, and
/// Review shows the server's fee (`quoteFee`), which wins where they
/// differ. The server's side is in `functions/test/money/`.
void main() {
  const slug = SignInHarness.slug;
  const k = RegistrationRobot.k;

  final form = RegistrationFormSpec(
    slug: slug,
    title: 'Convention 2027',
    timeZone: 'America/Chicago',
    startDate: DateTime.utc(2027, 7, 16),
    endDate: DateTime.utc(2027, 7, 18),
    dateOnly: true,
    blocks: const {RegistrationBlock.people},
    categories: const [
      EventCategory(id: 'child', name: 'Child', maxAge: 17, isChild: true),
      EventCategory(id: 'adult', name: 'Adult', minAge: 18),
    ],
    labels: const {
      'group': {'one': 'Family', 'other': 'Families'},
    },
    money: const FormMoney(
      currency: 'USD',
      prices: MoneySettings(
        byCategory: {'adult': 15000, 'child': 0},
        groupCap: 25000,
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
    await h.pump(tester, '/e/$slug', dark: dark, locale: locale);
    h.calls.registrationForms[slug] = spec ?? form;
    h.router.go('/e/$slug/register');
    await h.settle(tester);
    return (h, RegistrationRobot(tester, h));
  }

  Future<void> addPeople(RegistrationRobot r) async {
    await r.name(0, 'Asha Patel');
    await r.birthDate(0, '03/01/1980');
    await r.addPerson();
    await r.name(1, 'Dev Patel');
    await r.birthDate(1, '05/09/2016');
    await r.addPerson();
    await r.name(2, 'Mira Patel');
    await r.birthDate(2, '01/01/1982');
  }

  String amountOf(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key('$key.amount'))).data!;

  testWidgets('"Fee so far" grows as people are added, by age band, with '
      'the cap', (tester) async {
    final (h, r) = await open(tester);
    expect(find.byKey(const Key('$k.fee')), findsOneWidget);
    expect(amountOf(tester, '$k.fee.total'), r'$0');
    await r.name(0, 'Asha Patel');
    await r.birthDate(0, '03/01/1980');
    expect(amountOf(tester, '$k.fee.line.0'), r'$150');
    expect(find.text('Adult'), findsOneWidget);
    await r.addPerson();
    await r.name(1, 'Dev Patel');
    await r.birthDate(1, '05/09/2016');
    // A child is free.
    expect(amountOf(tester, '$k.fee.line.1'), 'Free');
    await r.addPerson();
    await r.name(2, 'Mira Patel');
    await r.birthDate(2, '01/01/1982');
    // Two adults, $300, capped at $250 for the family.
    expect(amountOf(tester, '$k.fee.cap'), r'-$50');
    expect(amountOf(tester, '$k.fee.total'), r'$250');
    await h.finish(tester);
  });

  testWidgets("Review shows the server's fee, which wins where it differs", (
    tester,
  ) async {
    final (h, r) = await open(tester);
    await addPeople(r);
    // The server knows something the device does not (here, a $10 group
    // price added since the form loaded).
    h.calls.quote = {
      'lines': [
        {
          'personId': 'new-0',
          'categoryId': 'adult',
          'pricedOn': 0,
          'amount': 15000,
        },
        {
          'personId': 'new-1',
          'categoryId': 'child',
          'pricedOn': 0,
          'amount': 0,
        },
        {
          'personId': 'new-2',
          'categoryId': 'adult',
          'pricedOn': 0,
          'amount': 15000,
        },
      ],
      'groupPrice': 1000,
      'capApplied': 6000,
      'addOns': <Object>[],
      'adjustments': 0,
      'total': 25000,
    };
    await r.next();
    expect(h.calls.quotes, hasLength(1));
    expect(h.calls.quotes.single['slug'], slug);
    expect(find.byKey(const Key('$k.review.fee')), findsOneWidget);
    expect(amountOf(tester, '$k.fee.groupPrice'), r'$10');
    expect(amountOf(tester, '$k.fee.total'), r'$250');
    expect(
      find.text(
        "Worked out from the event's prices. You'll see how to pay after you submit.",
      ),
      findsOneWidget,
    );
    await h.finish(tester);
  });

  testWidgets("if the server can't be asked, Review keeps the device's fee", (
    tester,
  ) async {
    final (h, r) = await open(tester);
    await addPeople(r);
    h.calls.failNext = Exception('offline');
    await r.next();
    expect(amountOf(tester, '$k.fee.total'), r'$250');
    await h.finish(tester);
  });

  testWidgets('an event without prices shows no fee', (tester) async {
    final (h, r) = await open(
      tester,
      spec: RegistrationFormSpec(
        slug: slug,
        title: 'Convention 2027',
        timeZone: 'America/Chicago',
        startDate: DateTime.utc(2027, 7, 16),
        blocks: const {RegistrationBlock.people},
      ),
    );
    await r.name(0, 'Asha Patel');
    expect(find.byKey(const Key('$k.fee')), findsNothing);
    await r.next();
    expect(find.byKey(const Key('$k.review.fee')), findsNothing);
    expect(h.calls.quotes, isEmpty);
    await h.finish(tester);
  });

  for (final locale in [null, const Locale('gu')]) {
    testWidgets('Req 53: the fee fits a 320 px phone at 200% text in dark '
        'mode (${locale?.languageCode ?? 'en'})', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (h, r) = await open(
        tester,
        size: const Size(320, 4000),
        dark: true,
        locale: locale,
      );
      // The date picker is driven in English only, as other journeys do.
      if (locale == null) {
        await addPeople(r);
      } else {
        await r.name(0, 'Asha Patel');
      }
      expect(tester.takeException(), isNull);
      expect(
        find.text(locale == null ? 'Fee so far' : 'અત્યાર સુધીની ફી'),
        findsOneWidget,
      );
      await r.next();
      expect(tester.takeException(), isNull);
      await h.finish(tester);
    });
  }
}
