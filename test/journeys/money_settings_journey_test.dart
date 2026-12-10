import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/i18n/script_fonts.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/core/services/url_launcher_service.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';

import '../harness/roles_harness.dart';
import '../harness/system_templates.dart';
import '../robots/roles_robot.dart';

/// #325 (Spec #321 Req 1, 3, 15, 24, 25b, 44, 53): Event settings → Fees and
/// payments. Finance (money.refund) sets prices, ways to pay, paying rules,
/// the donation box, the refund policy and receipt details; someone with
/// only event.manage reads them. Until the event's Stripe account is Ready
/// (#329, connected by the Owner only), card shows as not available and
/// "Payment needed to confirm" stays off. The server's checks are in
/// `functions/test/money/`.
void main() {
  late RolesHarness harness;
  const route = '/dashboard/event/${RolesHarness.eventId}/settings/money';
  const k = 'money.settings';

  Future<RolesRobot> open(
    WidgetTester tester, {
    String as = 'fin',
    Size size = const Size(375, 4000),
    Map<String, Object?>? money,
    Locale? locale,
    List<String> languages = const ['en'],
    String currency = 'USD',
    String? initialLocation,
    Map<String, Object?>? stripe,
    _Launcher? launcher,
    String timeZone = 'America/Chicago',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    harness = RolesHarness(
      signedInAs: as,
      initialLocation: initialLocation ?? route,
    );
    addTearDown(() async => harness.database.close());
    await harness.seed(
      roles: const {
        'owner': ['owner'],
        'fin': ['finance'],
        'manager': ['participant'],
        'sam': ['participant'],
      },
    );
    // Someone whose role manages the event but not its money.
    await harness.firestore
        .doc('events/${RolesHarness.eventId}/members/manager')
        .update({
          'permissions': ['event.manage', 'chat.send'],
        });
    final event = harness.firestore.doc('events/${RolesHarness.eventId}');
    await event.update({
      'templateId': 'convention',
      'timeZone': timeZone,
      'currency': currency,
      'languages': languages,
      'settings': {
        'categories': [
          {'id': 'child', 'name': 'Child', 'maxAge': 17, 'isChild': true},
          {'id': 'adult', 'name': 'Adult', 'minAge': 18},
        ],
        'money': ?money,
      },
    });
    if (stripe != null) {
      await harness.firestore
          .doc('events/${RolesHarness.eventId}/moneyAccount/current')
          .set(stripe);
    }
    await tester.pumpWidget(
      harness.buildApp(
        overrides: [
          systemTemplatesOverride(),
          urlLauncherProvider.overrideWithValue(launcher ?? _Launcher()),
        ],
        locale: locale,
      ),
    );
    final robot = RolesRobot(tester);
    await robot.settle();
    return robot;
  }

  Future<MoneySettings> saved() async {
    final doc = await harness.firestore
        .doc('events/${RolesHarness.eventId}')
        .get();
    return MoneySettings.fromMaps(
      (doc.data()!['settings'] as Map)['money'],
      null,
    );
  }

  bool switchOn(WidgetTester tester, String key) => tester
      .widget<Switch>(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(Switch),
        ),
      )
      .value;

  testWidgets("a new Convention event shows its template's ways to pay, no "
      'prices, and card as not available yet (Req 15)', (tester) async {
    final robot = await open(tester);
    expect(find.text('Fees and payments'), findsWidgets);
    robot.expectVisible(const Key('$k.stripe.status.notConnected'));
    expect(find.text('Not connected'), findsOneWidget);
    robot.expectVisible(const Key('$k.method.card.unavailable'));
    expect(switchOn(tester, '$k.method.card'), isTrue);
    expect(switchOn(tester, '$k.method.zelle'), isTrue);
    expect(switchOn(tester, '$k.method.check'), isTrue);
    expect(switchOn(tester, '$k.method.atCheckIn'), isTrue);
    expect(switchOn(tester, '$k.method.cash'), isFalse);
    // Nothing changed yet, so Save sends nothing.
    await robot.tap(const Key('$k.save'));
    expect(harness.calls.savedMoneySettings, isEmpty);
    await robot.finish();
  });

  testWidgets('Finance sets prices, ways to pay, paying rules, a donation, a '
      'refund policy and receipt details, and saves them (Req 44)', (
    tester,
  ) async {
    final robot = await open(tester);
    await robot.typeInto(const Key('$k.price.adult'), '150');
    await robot.typeInto(const Key('$k.price.child'), '0');
    await robot.typeInto(const Key('$k.price.groupCap'), '600');
    await robot.typeInto(const Key('$k.zelle.to'), 'treasurer@example.org');
    await robot.typeInto(const Key('$k.zelle.name'), 'Sample Nonprofit');
    await robot.typeInto(const Key('$k.check.payee'), 'Sample Nonprofit');
    await robot.typeInto(const Key('$k.check.address'), '1 Main St, Chicago');
    await robot.tap(const Key('$k.method.cash'));
    await robot.tap(const Key('$k.partPayments'));
    await robot.typeInto(const Key('$k.partMinimum'), '50');
    await robot.tap(const Key('$k.donation'));
    await robot.typeInto(const Key('$k.donation.heading'), 'Support us');
    await robot.typeInto(const Key('$k.donation.suggested'), '25, 51, 101');
    await robot.tap(const Key('$k.refund'));
    await robot.typeInto(const Key('$k.refund.after'), '0');
    await robot.tap(const Key('$k.refund.keepCardFee'));
    await robot.typeInto(const Key('$k.receipt.legalName'), 'Sample Inc.');
    await robot.typeInto(const Key('$k.receipt.ein'), '12-3456789');
    await robot.typeInto(const Key('$k.receipt.prefix'), 'dgc-2027');
    await robot.tap(const Key('$k.receipt.charity'));
    await robot.tap(const Key('$k.save'));
    await robot.finishTransition();

    expect(harness.calls.savedMoneySettings, hasLength(1));
    final money = await saved();
    expect(money.byCategory, {'adult': 15000, 'child': 0});
    expect(money.groupCap, 60000);
    expect(money.methods, {
      MoneyMethod.card,
      MoneyMethod.zelle,
      MoneyMethod.check,
      MoneyMethod.cash,
      MoneyMethod.atCheckIn,
    });
    expect(money.zelleTo, 'treasurer@example.org');
    expect(money.partPayments, isTrue);
    expect(money.partMinimum, 5000);
    expect(money.donation, isTrue);
    expect(money.suggested, [2500, 5100, 10100]);
    expect(money.refundPolicy?.keepCardFee, isTrue);
    expect(money.refundPolicy?.afterPercent, 0);
    expect(money.prefix, 'DGC-2027');
    expect(money.charity501c3, isTrue);
    expect(find.text('Fees and payments saved.'), findsOneWidget);
    await robot.finish();
  });

  testWidgets('problems show beside their fields and nothing is sent', (
    tester,
  ) async {
    final robot = await open(tester);
    await robot.typeInto(const Key('$k.price.adult'), '1.234');
    await robot.tap(const Key('$k.method.zelle'));
    await robot.tap(const Key('$k.method.zelle'));
    await robot.typeInto(const Key('$k.receipt.ein'), '123');
    await robot.tap(const Key('$k.receipt.charity'));
    await robot.tap(const Key('$k.save'));
    await robot.finishTransition();
    expect(harness.calls.savedMoneySettings, isEmpty);
    await robot.expectTextFound('Fix the highlighted fields, then save.');
    await robot.expectTextFound(
      'Enter an amount such as 150 or 150.50, up to 100,000.',
    );
    await robot.expectTextFound('Zelle needs the email or phone and the name.');
    await robot.expectTextFound('An EIN looks like 12-3456789.');
    await robot.expectTextFound('A 501(c)(3) needs its legal name and EIN.');
    await robot.finish();
  });

  testWidgets('"Payment needed to confirm" cannot be turned on before Stripe '
      'is ready (Req 25b)', (tester) async {
    final robot = await open(tester);
    final row = find.descendant(
      of: find.byKey(const Key('$k.paymentToConfirm')),
      matching: find.byType(Switch),
    );
    expect(tester.widget<Switch>(row).onChanged, isNull);
    await robot.finish();
  });

  testWidgets('a server refusal for Stripe not ready is explained', (
    tester,
  ) async {
    // The template's Zelle and check would need details, so this event
    // has its own ways to pay.
    final robot = await open(
      tester,
      money: {
        'paymentToConfirm': true,
        'methods': {
          'card': {'on': false},
          'zelle': {'on': false},
          'check': {'on': false},
          'cash': {'on': true},
          'atCheckIn': {'on': false},
        },
      },
    );
    // Already on (a later lost Ready), so it can be saved while on.
    await robot.typeInto(const Key('$k.price.adult'), '150');
    await robot.tap(const Key('$k.save'));
    await robot.finishTransition();
    await robot.expectTextFound(
      '"Payment needed to confirm" needs a ready Stripe account.',
    );
    await robot.finish();
  });

  testWidgets('someone with only event.manage reads the settings but cannot '
      'change them', (tester) async {
    final robot = await open(
      tester,
      as: 'manager',
      money: {
        'prices': {
          'byCategory': {'adult': 15000},
        },
      },
    );
    robot.expectVisible(const Key('$k.readOnly'));
    robot.expectHidden(const Key('$k.save'));
    final field = tester.widget<TextField>(
      find.byKey(const Key('$k.price.adult')),
    );
    expect(field.enabled, isFalse);
    expect(field.controller!.text, '150');
    await robot.finish();
  });

  testWidgets('someone with neither permission sees nothing', (tester) async {
    final robot = await open(tester, as: 'sam');
    robot.expectHidden(const Key('$k.body'));
    await robot.finish();
  });

  testWidgets('an event in a currency without cents gets only a note (Req 3)', (
    tester,
  ) async {
    final robot = await open(tester, currency: 'JPY');
    robot.expectVisible(const Key('$k.unsupported'));
    robot.expectHidden(const Key('$k.price.adult'));
    await robot.finish();
  });

  testWidgets('Finance, who cannot open Event settings, reaches it from '
      'the event; the Owner does through Event settings', (tester) async {
    var robot = await open(
      tester,
      initialLocation: '/dashboard/event/${RolesHarness.eventId}/hub',
    );
    await robot.expectFound(const Key('events.hub.money'));
    await robot.finish();

    robot = await open(
      tester,
      as: 'owner',
      initialLocation: '/dashboard/event/${RolesHarness.eventId}/hub',
    );
    robot.expectHidden(const Key('events.hub.money'));
    await robot.finish();
  });

  testWidgets('fits a 320 px phone at 200% text, in dark mode (Req 53)', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final robot = await open(
      tester,
      size: const Size(320, 16000),
      money: {
        'methods': {
          'zelle': {'on': true},
          'check': {'on': true},
        },
        'partPayments': {'on': true, 'minimum': 5000},
        'donation': {
          'on': true,
          'heading': {'en': 'Give'},
        },
        'refundPolicy': {'steps': <Object>[], 'afterPercent': 0},
      },
    );
    expect(tester.takeException(), isNull);
    for (final key in [
      '$k.method.card',
      '$k.method.zelle',
      '$k.method.cash',
      '$k.partPayments',
      '$k.donation',
      '$k.refund',
      '$k.refund.keepCardFee',
      '$k.receipt.charity',
      '$k.tier.add',
      '$k.refund.add',
      '$k.save',
    ]) {
      expect(
        tester.getSize(find.byKey(Key(key))).height,
        greaterThanOrEqualTo(48),
        reason: key,
      );
    }
    await robot.finish();
  });

  testWidgets('in Gujarati, with Gujarati boxes for the donation step and '
      'tiers, it fits a 320 px phone at 200% text', (tester) async {
    await tester.runAsync(
      () =>
          const AssetFontLoader().load('NotoSansGujarati', gujaratiFontAssets),
    );
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final robot = await open(
      tester,
      size: const Size(320, 16000),
      locale: const Locale('gu'),
      languages: const ['en', 'gu'],
      money: {
        'donation': {
          'on': true,
          'heading': {'en': 'Give', 'gu': 'દાન આપો'},
        },
        'prices': {
          'tiers': [
            {
              'until': DateTime.utc(2027, 3).millisecondsSinceEpoch,
              'label': {'en': 'Early-bird'},
              'byCategory': {'adult': 12500},
            },
          ],
        },
      },
    );
    expect(tester.takeException(), isNull);
    expect(find.text('ચુકવણીની રીતો'), findsOneWidget);
    robot.expectVisible(const Key('$k.donation.heading.gu'));
    robot.expectVisible(const Key('$k.tier.0.name.gu'));
    expect(find.text('દાન આપો'), findsOneWidget);
    await robot.finish();
  });

  group("the event's Stripe account (Spec #321 Req 5; #329)", () {
    const st = '$k.stripe';

    testWidgets('the Owner connects: Stripe\'s page opens and the status '
        'turns to Verification pending', (tester) async {
      final launcher = _Launcher();
      final robot = await open(tester, as: 'owner', launcher: launcher);
      robot.expectVisible(const Key('$st.status.notConnected'));
      expect(find.text('Connect Stripe'), findsOneWidget);
      robot.expectHidden(const Key('$st.disconnect'));
      await robot.tap(const Key('$st.connect'));
      await robot.settle();
      // The country comes first: it starts from the event's time zone and
      // can never change in Stripe.
      expect(harness.calls.stripeActions, isEmpty);
      expect(
        tester
            .widget<CpListRow>(find.byKey(const Key('$st.country.US')))
            .selected,
        isTrue,
      );
      expect(find.textContaining("can't be changed later"), findsOneWidget);
      await robot.tap(const Key('$st.country.CA'));
      await robot.tap(const Key('$st.country.continue'));
      await robot.settle();
      expect(harness.calls.stripeActions, [
        'connect:${RolesHarness.eventId}:CA',
      ]);
      expect(launcher.opened, [
        Uri.parse('https://connect.stripe.test/setup/acct_1'),
      ]);
      expect(
        find.text("Finish the steps on Stripe's page, then come back here."),
        findsOneWidget,
      );
      robot.expectVisible(const Key('$st.status.pending'));
      expect(find.text('Continue Stripe setup'), findsOneWidget);
      robot.expectVisible(const Key('$st.disconnect'));
      // Card and "Payment needed to confirm" still wait for Ready.
      robot.expectVisible(const Key('$k.method.card.unavailable'));
      await robot.finish();
    });

    testWidgets('Ready: card is offered, "Payment needed to confirm" can be '
        'turned on, and the Owner can disconnect', (tester) async {
      final robot = await open(
        tester,
        as: 'owner',
        stripe: const {'accountId': 'acct_1', 'status': 'ready'},
      );
      robot.expectVisible(const Key('$st.status.ready'));
      robot.expectHidden(const Key('$st.connect'));
      robot.expectHidden(const Key('$k.method.card.unavailable'));
      final toggle = tester.widget<CpSwitchRow>(
        find.byKey(const Key('$k.paymentToConfirm')),
      );
      expect(toggle.onChanged, isNotNull);
      await robot.tap(const Key('$st.disconnect'));
      await robot.tap(const Key('$st.disconnect.confirm'));
      await robot.settle();
      expect(harness.calls.stripeActions, [
        'disconnect:${RolesHarness.eventId}',
      ]);
      robot.expectVisible(const Key('$st.status.notConnected'));
      await robot.finish();
    });

    testWidgets('the country starts from a UK time zone; closing the '
        'question connects nothing', (tester) async {
      final robot = await open(tester, as: 'owner', timeZone: 'Europe/London');
      await robot.tap(const Key('$st.connect'));
      await robot.settle();
      expect(
        tester
            .widget<CpListRow>(find.byKey(const Key('$st.country.GB')))
            .selected,
        isTrue,
      );
      await tester.tapAt(const Offset(10, 10));
      await robot.settle();
      expect(harness.calls.stripeActions, isEmpty);
      await robot.finish();
    });

    testWidgets('Continue Stripe setup asks no country: the account has one', (
      tester,
    ) async {
      final launcher = _Launcher();
      final robot = await open(
        tester,
        as: 'owner',
        launcher: launcher,
        stripe: const {'accountId': 'acct_1', 'status': 'pending'},
      );
      await robot.tap(const Key('$st.connect'));
      await robot.settle();
      robot.expectHidden(const Key('$st.country.continue'));
      expect(harness.calls.stripeActions, ['connect:${RolesHarness.eventId}']);
      expect(launcher.opened, hasLength(1));
      await robot.finish();
    });

    testWidgets('without Ready, "Payment needed to confirm" cannot be turned '
        'on', (tester) async {
      final robot = await open(
        tester,
        as: 'owner',
        stripe: const {'accountId': 'acct_1', 'status': 'pending'},
      );
      final toggle = tester.widget<CpSwitchRow>(
        find.byKey(const Key('$k.paymentToConfirm')),
      );
      expect(toggle.onChanged, isNull);
      await robot.finish();
    });

    testWidgets('Finance sees the status but only the Owner connects', (
      tester,
    ) async {
      final robot = await open(
        tester,
        stripe: const {'accountId': 'acct_1', 'status': 'pending'},
      );
      robot.expectVisible(const Key('$st.status.pending'));
      robot.expectVisible(const Key('$st.ownerOnly'));
      robot.expectHidden(const Key('$st.connect'));
      robot.expectHidden(const Key('$st.disconnect'));
      await robot.finish();
    });

    testWidgets('a refusal says why', (tester) async {
      final robot = await open(tester, as: 'owner');
      harness.calls.stripeRefusal = 'currencyUnsupported';
      await robot.tap(const Key('$st.connect'));
      await robot.settle();
      await robot.tap(const Key('$st.country.continue'));
      await robot.settle();
      expect(
        find.text("Card payments aren't available in this event's currency."),
        findsOneWidget,
      );
      await robot.finish();
    });

    testWidgets('works at 320 px, 200% text, in dark mode and Gujarati', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final robot = await open(
        tester,
        as: 'owner',
        size: const Size(320, 9000),
        locale: const Locale('gu'),
        stripe: const {'accountId': 'acct_1', 'status': 'pending'},
      );
      expect(find.text('ચકાસણી બાકી'), findsOneWidget);
      expect(find.text('Stripe ની ગોઠવણ ચાલુ રાખો'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await robot.finish();
    });
  });
}

/// Records the pages Connect opens instead of opening them.
class _Launcher implements IUrlLauncher {
  final opened = <Uri>[];

  @override
  Future<bool> launch(Uri uri) async {
    opened.add(uri);
    return true;
  }
}
