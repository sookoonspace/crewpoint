import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/i18n/script_fonts.dart';
import 'package:crewpoint_app/app/core/services/i_auth_service.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/custom_field.dart';
import 'package:crewpoint_app/app/features/registration/domain/my_registration.dart';
import 'package:crewpoint_app/app/features/registration/domain/public_event.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_form.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';

import '../test/harness/sign_in_harness.dart';
import '../test/robots/registration_robot.dart';

/// Stage 2A registration acceptance (#242). Test names start with the
/// scenario ID from docs/testing/CREWPOINT_CONVENTION_TEST_v4.md.
void main() {
  const slug = SignInHarness.slug;
  const k = RegistrationRobot.k;

  testWidgets('B-09 Savita registers on the web in Gujarati: form, review, '
      'confirmation and her registration', (tester) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = SignInHarness(
      signedInAs: const AuthUser(uid: 'savita', email: 'savita@example.com'),
    );
    await h.pump(tester, '/e/$slug', locale: const Locale('gu'));
    h.calls.registrationForms[slug] = RegistrationFormSpec(
      slug: slug,
      title: 'Derod Gaam Convention 2027',
      titleGu: 'દેરોદ ગામ સંમેલન 2027',
      timeZone: 'America/Chicago',
      startDate: DateTime.utc(2027, 7, 16),
      endDate: DateTime.utc(2027, 7, 18),
      dateOnly: true,
      blocks: const {RegistrationBlock.people, RegistrationBlock.contact},
      sections: const [
        RegistrationSection(
          id: 'food',
          name: LocalText('Food', gu: 'ભોજન'),
          fieldIds: ['diet'],
        ),
      ],
      categories: const [EventCategory(id: 'adult', name: 'Adult', minAge: 18)],
      fields: const [
        CustomField(
          id: 'diet',
          label: 'Diet',
          labelGu: 'ભોજન પસંદગી',
          type: FieldType.singleChoice,
          options: ['V', 'J', 'N'],
          optionsGu: ['શાકાહારી', 'જૈન', 'માંસાહારી'],
          required: true,
        ),
      ],
    );
    h.router.go('/e/$slug/register');
    await h.settle(tester);
    final r = RegistrationRobot(tester, h);

    expect(find.text('કોણ આવે છે'), findsOneWidget);
    expect(r.progress, 'પગલું 1 માંથી 4');
    await r.name(0, 'સવિતા મિસ્ત્રી');
    // The Gujarati date picker's input mode reads dd/MM/yyyy.
    await r.tap(const Key('$k.person.0.birthDate'));
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await h.settle(tester);
    await tester.enterText(find.byType(TextField).last, '01/01/1953');
    await tester.tap(find.text('ઓકે'));
    await h.settle(tester);
    await r.next();
    // The organizer's own section, question and choices in Gujarati (#254).
    expect(find.text('ભોજન'), findsOneWidget);
    expect(
      find.textContaining('ભોજન પસંદગી', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('શાકાહારી'), findsOneWidget);
    expect(find.text('V'), findsNothing);
    await r.choose(0, 'diet', 'V');
    await r.next();
    await r.next();
    expect(find.text('તપાસો અને સબમિટ કરો'), findsOneWidget);
    expect(find.text('ફેરફાર કરો'), findsNWidgets(3));
    await r.submit();
    expect(h.calls.submissions.single['people'], [
      {
        'name': 'સવિતા મિસ્ત્રી',
        'birthDate': '1953-01-01',
        'answers': {'diet': 'V'},
      },
    ]);
    expect(find.text('તમારી નોંધણી થઈ ગઈ છે'), findsOneWidget);

    h.calls.myRegistrations[slug] = const MyRegistrationView(
      title: 'Derod Gaam Convention 2027',
      titleGu: 'દેરોદ ગામ સંમેલન 2027',
      timeZone: 'America/Chicago',
      registration: MyRegistration(
        status: 'submitted',
        people: [MyPerson(name: 'સવિતા મિસ્ત્રી')],
      ),
    );
    await r.tap(const Key('$k.result.mine'));
    expect(find.text('મારી નોંધણી'), findsNothing); // the event's own title
    expect(find.text('દેરોદ ગામ સંમેલન 2027'), findsOneWidget);
    expect(find.text('સબમિટ થયું'), findsOneWidget);
    expect(find.text('સવિતા મિસ્ત્રી'), findsOneWidget);
    await h.finish(tester);
  });

  const derod = PublicEvent(
    state: PublicEventState.open,
    slug: slug,
    title: 'Derod Gaam Convention 2027',
    titleGu: 'દેરોદ ગામ સંમેલન 2027',
    description: 'Three days together in Chicago.',
    descriptionGu: 'શિકાગોમાં ત્રણ દિવસ સાથે.',
    timeZone: 'America/Chicago',
    mode: RegistrationMode.open,
  );

  testWidgets('A-03 the event page shows the event name and description in '
      'English, and in Gujarati spelled દેરોદ', (tester) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final english = SignInHarness();
    english.calls.eventPages[slug] = derod;
    await english.pump(tester, '/e/$slug');
    expect(find.text('Derod Gaam Convention 2027'), findsOneWidget);
    expect(find.text('Three days together in Chicago.'), findsOneWidget);
    await english.finish(tester);

    final gujarati = SignInHarness();
    gujarati.calls.eventPages[slug] = derod;
    await gujarati.pump(tester, '/e/$slug', locale: const Locale('gu'));
    expect(find.text('દેરોદ ગામ સંમેલન 2027'), findsOneWidget);
    expect(find.text('શિકાગોમાં ત્રણ દિવસ સાથે.'), findsOneWidget);
    expect(find.textContaining('ડેરોડ'), findsNothing);
    await gujarati.finish(tester);
  });

  testWidgets('U-03 Gujarati renders on a 320 px phone at 200% text with the '
      'Gujarati font, in light and dark', (tester) async {
    await tester.runAsync(
      () =>
          const AssetFontLoader().load('NotoSansGujarati', gujaratiFontAssets),
    );
    tester.view.physicalSize = const Size(320, 6000);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final dark in [false, true]) {
      final h = SignInHarness();
      h.calls.eventPages[slug] = derod;
      await h.pump(tester, '/e/$slug', locale: const Locale('gu'), dark: dark);
      expect(tester.takeException(), isNull);
      final title = tester.widget<Text>(find.text('દેરોદ ગામ સંમેલન 2027'));
      expect(title.style?.fontFamilyFallback, contains('NotoSansGujarati'));
      await h.finish(tester);
    }
  });
}
