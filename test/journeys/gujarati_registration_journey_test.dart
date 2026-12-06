import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/custom_field.dart';
import 'package:crewpoint_app/app/features/registration/domain/my_registration.dart';
import 'package:crewpoint_app/app/features/registration/domain/public_event.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_form.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';
import 'package:crewpoint_app/app/features/registration/domain/waivers.dart';

import '../harness/sign_in_harness.dart';
import '../robots/registration_robot.dart';

/// #254 (Spec #233 Req 57, 58; Testing Strategy 4): the registration path
/// in Gujarati, end to end. A visitor who is not signed in opens the event
/// page, signs in with a phone code, fills in the form, accepts a waiver,
/// checks the review, submits and opens their registration, seeing the
/// organizer's Gujarati and the app's Gujarati all the way, and English
/// only where the organizer gave no Gujarati.
void main() {
  const slug = SignInHarness.slug;
  const k = RegistrationRobot.k;
  const labels = {
    'group': {
      'one': 'Family',
      'other': 'Families',
      'gu': {'one': 'પરિવાર', 'other': 'પરિવારો'},
    },
  };

  testWidgets('a visitor registers in Gujarati, from the event page to their '
      'registration', (tester) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final h = SignInHarness();
    h.calls.eventPages[slug] = const PublicEvent(
      state: PublicEventState.open,
      slug: slug,
      title: 'Derod Gaam Convention 2027',
      titleGu: 'દેરોદ ગામ સંમેલન 2027',
      description: 'Three days together in Chicago.',
      descriptionGu: 'શિકાગોમાં ત્રણ દિવસ સાથે.',
      timeZone: 'America/Chicago',
      mode: RegistrationMode.open,
      included: LocalText('Lunch and dinner', gu: 'બપોરનું અને રાતનું ભોજન'),
      labels: labels,
    );
    h.calls.registrationForms[slug] = const RegistrationFormSpec(
      slug: slug,
      title: 'Derod Gaam Convention 2027',
      titleGu: 'દેરોદ ગામ સંમેલન 2027',
      timeZone: 'America/Chicago',
      blocks: {
        RegistrationBlock.people,
        RegistrationBlock.ageOnly,
        RegistrationBlock.waivers,
        RegistrationBlock.contact,
      },
      labels: labels,
      sections: [
        RegistrationSection(
          id: 'food',
          name: LocalText('Food', gu: 'ભોજન વિશે'),
          fieldIds: ['diet', 'note'],
        ),
      ],
      fields: [
        CustomField(
          id: 'diet',
          label: 'Diet',
          labelGu: 'ભોજન',
          type: FieldType.singleChoice,
          options: ['Veg', 'Jain'],
          optionsGu: ['શાકાહારી', 'જૈન'],
          required: true,
        ),
        // No Gujarati given: the English shows.
        CustomField(id: 'note', label: 'Anything else?', type: FieldType.text),
      ],
      waivers: [
        Waiver(
          id: 'hall',
          title: LocalText('Hall rules', gu: 'હૉલના નિયમો'),
          text: LocalText('[PLACEHOLDER]', gu: '[નમૂનો]'),
          required: true,
        ),
      ],
    );
    await h.pump(tester, '/e/$slug', locale: const Locale('gu'));
    final r = RegistrationRobot(tester, h);

    // The event page: the organizer's Gujarati name, description and what
    // is included.
    expect(find.text('દેરોદ ગામ સંમેલન 2027'), findsOneWidget);
    expect(find.text('શિકાગોમાં ત્રણ દિવસ સાથે.'), findsOneWidget);
    expect(find.text('બપોરનું અને રાતનું ભોજન'), findsOneWidget);
    expect(find.text('Derod Gaam Convention 2027'), findsNothing);
    await r.tap(const Key('events.page.register'));

    // Sign-in, in Gujarati, under the event's Gujarati name.
    expect(find.byKey(const Key('auth.light.phone')), findsOneWidget);
    expect(find.text('દેરોદ ગામ સંમેલન 2027'), findsWidgets);
    expect(find.text('Google સાથે આગળ વધો'), findsOneWidget);
    await r.type(const Key('auth.light.phone'), '(312) 555-0142');
    await r.tap(const Key('auth.light.sendCode'));
    await r.type(const Key('auth.light.code'), '123456');
    await r.tap(const Key('auth.light.confirmCode'));

    // People.
    expect(find.text('કોણ આવે છે'), findsOneWidget);
    await r.name(0, 'સવિતા મિસ્ત્રી');
    await r.type(const Key('$k.person.0.age'), '73');
    await r.next();

    // The organizer's section, question and choices in Gujarati; a question
    // with no Gujarati stays English.
    expect(find.text('ભોજન વિશે'), findsWidgets);
    expect(find.text('શાકાહારી'), findsOneWidget);
    expect(find.text('જૈન'), findsOneWidget);
    expect(find.text('Veg'), findsNothing);
    expect(
      find.textContaining('Anything else?', findRichText: true),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('જરૂરી')), findsWidgets);
    await r.choose(0, 'diet', 'Jain');
    await r.next();

    // The waiver in Gujarati.
    expect(find.text('હૉલના નિયમો'), findsOneWidget);
    expect(find.text('Hall rules'), findsNothing);
    await r.acceptWaiver('hall', 0);
    await r.next();

    // Contact, then the review.
    await r.type(const Key('$k.email'), 'savita@example.com');
    await r.next();
    expect(find.text('તપાસો અને સબમિટ કરો'), findsOneWidget);
    expect(find.text('જૈન'), findsOneWidget);
    await r.submit();

    // Answers keep the English choice; the result is in Gujarati.
    final person =
        (h.calls.submissions.single['people']! as List).single
            as Map<String, Object?>;
    expect(person['name'], 'સવિતા મિસ્ત્રી');
    expect(person['answers'], {'diet': 'Jain'});
    expect(find.text('તમારી નોંધણી થઈ ગઈ છે'), findsOneWidget);
    expect(find.textContaining('દેરોદ ગામ સંમેલન 2027'), findsWidgets);

    // Their registration: the event's Gujarati name, status and note.
    h.calls.myRegistrations[slug] = const MyRegistrationView(
      title: 'Derod Gaam Convention 2027',
      titleGu: 'દેરોદ ગામ સંમેલન 2027',
      timeZone: 'America/Chicago',
      labels: labels,
      registration: MyRegistration(
        status: 'submitted',
        groupName: 'મિસ્ત્રી',
        people: [MyPerson(name: 'સવિતા મિસ્ત્રી')],
      ),
      note: LocalText('See you there', gu: 'ત્યાં મળીશું'),
    );
    await r.tap(const Key('$k.result.mine'));
    expect(find.text('દેરોદ ગામ સંમેલન 2027'), findsOneWidget);
    expect(find.text('સબમિટ થયું'), findsOneWidget);
    expect(find.text('સવિતા મિસ્ત્રી'), findsOneWidget);
    expect(find.text('ત્યાં મળીશું'), findsOneWidget);
    expect(find.text('See you there'), findsNothing);
    expect(tester.takeException(), isNull);
    await h.finish(tester);
  });
}
