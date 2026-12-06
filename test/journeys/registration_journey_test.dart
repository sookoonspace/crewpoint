import 'package:crewpoint_app/app/features/registration/domain/public_event.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/event.dart';
import 'package:crewpoint_app/app/core/services/i_auth_service.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/custom_field.dart';
import 'package:crewpoint_app/app/features/registration/domain/my_registration.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_form.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';
import 'package:crewpoint_app/app/features/registration/domain/waivers.dart';

import '../harness/sign_in_harness.dart';
import '../robots/registration_robot.dart';

/// #242 (Spec #233 Req 2, 16-21, 25, 33, User Story 1): a family registers
/// on an open event from its page, signing in by email link, through the
/// form's steps, the review and Submit, to the confirmation; and a full
/// event puts the whole group on the waitlist. The server's side is in
/// `functions/test/registration/submitRegistration.test.ts`.
void main() {
  const slug = SignInHarness.slug;
  const k = RegistrationRobot.k;
  const register = '/e/$slug/register';

  final form = RegistrationFormSpec(
    slug: slug,
    title: 'Convention 2027',
    timeZone: 'America/Chicago',
    startDate: DateTime.utc(2027, 7, 16),
    endDate: DateTime.utc(2027, 7, 18),
    dateOnly: true,
    blocks: const {
      RegistrationBlock.people,
      RegistrationBlock.stay,
      RegistrationBlock.sessionChoices,
      RegistrationBlock.contact,
    },
    sections: const [
      RegistrationSection(
        id: 'food',
        name: LocalText('Food'),
        fieldIds: ['diet', 'kids', 'hotel'],
      ),
    ],
    conditions: const {'kids': CategoryCondition('child')},
    categories: const [
      EventCategory(id: 'child', name: 'Child', maxAge: 17, isChild: true),
      EventCategory(id: 'adult', name: 'Adult', minAge: 18),
    ],
    fields: const [
      CustomField(
        id: 'diet',
        label: 'Diet',
        type: FieldType.singleChoice,
        options: ['Veg', 'Jain'],
        required: true,
      ),
      CustomField(
        id: 'kids',
        label: 'Kids activities',
        type: FieldType.yesNo,
        required: true,
      ),
      CustomField(
        id: 'hotel',
        label: 'Hotel',
        type: FieldType.singleChoice,
        options: ['Hilton', 'Marriott'],
        scope: FieldScope.group,
      ),
    ],
    choices: [
      [
        ChoiceSession(
          id: 'park',
          title: 'Park meal',
          startAt: DateTime.utc(2027, 7, 17, 17),
        ),
        ChoiceSession(
          id: 'lunch',
          title: 'Hotel lunch',
          startAt: DateTime.utc(2027, 7, 17, 17, 30),
        ),
      ],
    ],
    labels: const {
      'group': {'one': 'Family', 'other': 'Families'},
    },
  );

  Future<(SignInHarness, RegistrationRobot)> open(
    WidgetTester tester, {
    AuthUser? signedInAs = const AuthUser(
      uid: 'asha',
      email: 'asha@example.com',
    ),
    RegistrationFormSpec? spec,
    Size size = const Size(400, 2400),
    bool dark = false,
    Locale? locale,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = SignInHarness(signedInAs: signedInAs);
    // From the event page, so the form below is the one Register loads.
    await h.pump(tester, '/e/$slug', dark: dark, locale: locale);
    h.calls.registrationForms[slug] = spec ?? form;
    if (signedInAs != null) {
      h.router.go(register);
      await h.settle(tester);
    }
    return (h, RegistrationRobot(tester, h));
  }

  /// Fills the whole form for Asha and her son Dev, ending on the review.
  Future<void> fillForm(RegistrationRobot r) async {
    expect(r.progress, 'Step 1 of 6');
    await r.name(0, 'Asha Patel');
    await r.birthDate(0, '03/01/1980');
    await r.addPerson();
    await r.name(1, 'Dev Patel');
    await r.birthDate(1, '05/09/2016');
    // Two people: the group gets a name, in the event's word.
    expect(find.text('Family name'), findsOneWidget);
    await r.type(const Key('$k.groupName'), 'Patel family');
    await r.next();

    expect(r.progress, 'Step 2 of 6');
    await r.chooseForGroup('hotel', 'Hilton');
    await r.choose(0, 'diet', 'Jain');
    await r.choose(1, 'diet', 'Veg');
    // Kids activities is asked of Dev, a child, and not of Asha (Req 18).
    expect(find.byKey(const Key('$k.answer.0.kids')), findsNothing);
    await r.choose(1, 'kids', 'yes');
    await r.next();

    expect(r.progress, 'Step 3 of 6');
    await r.next();

    expect(r.progress, 'Step 4 of 6');
    // The park meal and the hotel lunch are one either/or choice (W-01).
    expect(
      find.text('At the same time: choose one, or neither.'),
      findsNWidgets(2),
    );
    await r.session(0, 'park');
    await r.session(1, 'lunch');
    await r.next();

    expect(r.progress, 'Step 5 of 6');
    await r.type(const Key('$k.phone'), '312 555 0100');
    await r.next();
    expect(r.progress, 'Step 6 of 6');
  }

  testWidgets('User Story 1: a family registers from the event page, '
      'signing in by email link, through review to the confirmation', (
    tester,
  ) async {
    final (h, r) = await open(tester, signedInAs: null);
    await r.tap(const Key('events.page.register'));
    // Signed out: the light sign-in, then the email link opened here.
    await r.type(const Key('auth.light.email'), 'asha@example.com');
    await r.tap(const Key('auth.light.sendLink'));
    h.auth.linkEmails['ok1'] = 'asha@example.com';
    h.router.go(
      '/auth/link?to=${Uri.encodeComponent(register)}&apiKey=k'
      '&oobCode=ok1&mode=signIn&lang=en',
    );
    await h.settle(tester);
    // Let the page transition back to the form finish.
    await tester.pump(const Duration(seconds: 1));
    expect(h.location, register);

    await fillForm(r);
    // The review lists every person and answer, with Edit per step.
    expect(find.text('Asha Patel'), findsWidgets);
    expect(find.text('Dev Patel: Kids activities'), findsOneWidget);
    expect(find.text('Park meal'), findsOneWidget);
    expect(find.text('Hotel lunch'), findsOneWidget);
    await r.tap(const Key('$k.review.people.edit'));
    expect(r.progress, 'Step 1 of 6');
    for (var i = 0; i < 5; i++) {
      await r.next();
    }

    await r.submit();
    // A double tap is one submission (Req 25).
    expect(h.calls.submissions, hasLength(1));
    final sent = h.calls.submissions.single;
    expect(sent['groupName'], 'Patel family');
    expect(sent['groupAnswers'], {'hotel': 'Hilton'});
    expect(sent['contact'], {
      'email': 'asha@example.com',
      'phone': '312 555 0100',
    });
    final people = (sent['people']! as List).cast<Map<String, Object?>>();
    expect(people.first, {
      'name': 'Asha Patel',
      'birthDate': '1980-03-01',
      'answers': {'diet': 'Jain'},
      'signUps': ['park'],
    });
    expect(people.last['answers'], {'diet': 'Veg', 'kids': true});

    expect(find.byKey(const Key('$k.result.submitted')), findsOneWidget);
    expect(find.text("You're registered"), findsOneWidget);
    await r.tap(const Key('$k.result.mine'));
    expect(h.location, '/e/$slug/registration');
    await h.finish(tester);
  });

  testWidgets('Req 21: problems are checked on Submit, beside their fields '
      'with a count at the top, and nothing is sent', (tester) async {
    final (h, r) = await open(tester);
    for (var i = 0; i < 5; i++) {
      await r.next();
    }
    await r.submit();
    expect(h.calls.submissions, isEmpty);
    // Back to the first step with a problem: People.
    expect(r.progress, 'Step 1 of 6');
    expect(find.text('3 things to fix'), findsOneWidget);
    expect(find.text('Enter a name.'), findsOneWidget);
    expect(find.text('Enter a birth date.'), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('Req 2: someone registering alone sees no group words', (
    tester,
  ) async {
    final (h, _) = await open(tester);
    expect(find.text('Family name'), findsNothing);
    await h.finish(tester);
  });

  testWidgets('Req 33: a full event puts the whole group on the waitlist, '
      'with its number', (tester) async {
    final (h, r) = await open(tester);
    h.calls.nextSubmitResult = const SubmitResult(
      registrationId: 'r9',
      status: 'waitlisted',
      waitlistPosition: 4,
    );
    await fillForm(r);
    await r.submit();
    expect(find.byKey(const Key('$k.result.waitlisted')), findsOneWidget);
    expect(find.text("You're on the waitlist, number 4"), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('someone who has already registered is sent to their '
      'registration', (tester) async {
    final (h, _) = await open(
      tester,
      spec: RegistrationFormSpec(
        slug: slug,
        title: form.title,
        timeZone: form.timeZone,
        registration: const ExistingRegistration(status: 'submitted'),
      ),
    );
    expect(find.byKey(const Key('$k.already')), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('Spec #233 Req 57, 58: in Gujarati the organizer\'s Gujarati '
      'section, question and choices show, with Gujarati words around them', (
    tester,
  ) async {
    final gujarati = RegistrationFormSpec(
      slug: slug,
      title: 'Convention 2027',
      titleGu: 'સંમેલન 2027',
      timeZone: 'America/Chicago',
      startDate: DateTime.utc(2027, 7, 16),
      dateOnly: true,
      blocks: const {RegistrationBlock.people, RegistrationBlock.contact},
      sections: const [
        RegistrationSection(
          id: 'food',
          name: LocalText('Food', gu: 'ભોજન વિશે'),
          fieldIds: ['diet', 'note'],
        ),
      ],
      fields: const [
        CustomField(
          id: 'diet',
          label: 'Diet',
          labelGu: 'ભોજન',
          type: FieldType.singleChoice,
          options: ['Veg', 'Jain'],
          optionsGu: ['', 'જૈન'],
          required: true,
        ),
        // No Gujarati typed: the English shows.
        CustomField(id: 'note', label: 'Anything else?', type: FieldType.text),
      ],
    );
    final (h, r) = await open(
      tester,
      spec: gujarati,
      locale: const Locale('gu'),
    );
    // The event's Gujarati name heads the form (#254).
    expect(find.text('સંમેલન 2027'), findsOneWidget);
    await r.name(0, 'Asha Patel');
    await r.next();
    expect(find.text('ભોજન વિશે'), findsWidgets);
    expect(find.textContaining('ભોજન', findRichText: true), findsWidgets);
    expect(find.textContaining('Diet', findRichText: true), findsNothing);
    expect(find.text('જૈન'), findsOneWidget);
    expect(find.text('Veg'), findsOneWidget);
    expect(find.text('Jain'), findsNothing);
    expect(
      find.textContaining('Anything else?', findRichText: true),
      findsOneWidget,
    );
    // Screen readers hear "required" in Gujarati.
    expect(find.bySemanticsLabel(RegExp('જરૂરી')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('required')), findsNothing);
    await r.choose(0, 'diet', 'Jain');
    await r.next();
    await r.next();
    // The review shows the Gujarati question and choice.
    expect(find.textContaining('ભોજન'), findsWidgets);
    expect(find.text('જૈન'), findsOneWidget);
    await h.finish(tester);
  });

  for (final locale in [null, const Locale('gu')]) {
    testWidgets('Req 71: every step fits a 320 px phone at 200% text in dark '
        'mode (${locale?.languageCode ?? 'en'})', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (h, r) = await open(
        tester,
        size: const Size(320, 2400),
        dark: true,
        locale: locale,
      );
      // With the save indicator showing, offline (#243).
      h.connectivity.online = false;
      await r.addPerson();
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(find.byKey(const Key('$k.saveState.offline')), findsOneWidget);
      for (var step = 0; step < 6; step++) {
        expect(tester.takeException(), isNull, reason: 'step ${step + 1}');
        if (step < 5) await r.next();
      }
      await r.submit();
      expect(tester.takeException(), isNull, reason: 'problems shown');
      await h.finish(tester);
    });
  }

  group('my registration', () {
    MyRegistrationView view({
      String status = 'submitted',
      int? position,
      LocalText? note,
      String? titleGu,
    }) => MyRegistrationView(
      title: 'Convention 2027',
      titleGu: titleGu,
      timeZone: 'America/Chicago',
      registration: MyRegistration(
        status: status,
        waitlistPosition: position,
        submittedAt: DateTime.utc(2026, 12, 1, 18),
        groupName: 'Patel family',
        people: const [
          MyPerson(name: 'Asha Patel', categoryId: 'adult'),
          MyPerson(name: 'Dev Patel', categoryId: 'child'),
        ],
      ),
      note: note,
    );

    testWidgets('after Submit, the family sees its status, who is in it, '
        "and the organizer's note (Req 19, B-07)", (tester) async {
      final (h, r) = await open(tester);
      h.calls.myRegistrations[slug] = view(
        note: const LocalText('Book at hotel.example with code CONV27'),
      );
      await fillForm(r);
      await r.submit();
      await r.tap(const Key('$k.result.mine'));
      expect(h.location, '/e/$slug/registration');
      expect(
        find.byKey(const Key('registration.mine.status.submitted')),
        findsOneWidget,
      );
      expect(find.text('Submitted'), findsOneWidget);
      expect(find.text('Sent Tue, Dec 1, 2026'), findsOneWidget);
      expect(find.text('Patel family'), findsOneWidget);
      expect(find.text('Dev Patel'), findsOneWidget);
      expect(
        find.text('Book at hotel.example with code CONV27'),
        findsOneWidget,
      );
      await h.finish(tester);
    });

    testWidgets('a waitlisted family sees its number and no note', (
      tester,
    ) async {
      final (h, _) = await open(tester);
      h.calls.myRegistrations[slug] = view(status: 'waitlisted', position: 3);
      h.router.go('/e/$slug/registration');
      await h.settle(tester);
      expect(find.text('Waitlisted, number 3'), findsOneWidget);
      expect(
        find.text("If places free up, we'll email you an offer."),
        findsOneWidget,
      );
      expect(find.byKey(const Key('registration.mine.note')), findsNothing);
      await h.finish(tester);
    });

    testWidgets('with no registration yet, it offers Register', (tester) async {
      final (h, r) = await open(tester);
      h.router.go('/e/$slug/registration');
      await h.settle(tester);
      expect(find.byKey(const Key('registration.mine.none')), findsOneWidget);
      await r.tap(const Key('registration.mine.register'));
      expect(h.location, register);
      await h.finish(tester);
    });

    testWidgets('Req 71: fits a 320 px phone at 200% text in dark mode, in '
        'Gujarati', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (h, _) = await open(
        tester,
        size: const Size(320, 2400),
        dark: true,
        locale: const Locale('gu'),
      );
      h.calls.myRegistrations[slug] = view(
        status: 'waitlisted',
        position: 12,
        note: const LocalText('Note', gu: 'નોંધ'),
        titleGu: 'સંમેલન 2027',
      );
      h.router.go('/e/$slug/registration');
      await h.settle(tester);
      expect(find.text('રાહ યાદીમાં, નંબર 12'), findsOneWidget);
      // The event's Gujarati name heads the page (#254).
      expect(find.text('સંમેલન 2027'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await h.finish(tester);
    });
  });

  group('#243 drafts and connection loss', () {
    /// [form] with a server copy of the form as typed.
    RegistrationFormSpec withServerDraft(
      RegistrationDraft draft,
      DateTime savedAt,
    ) => RegistrationFormSpec(
      slug: form.slug,
      title: form.title,
      timeZone: form.timeZone,
      startDate: form.startDate,
      endDate: form.endDate,
      dateOnly: form.dateOnly,
      blocks: form.blocks,
      sections: form.sections,
      conditions: form.conditions,
      categories: form.categories,
      fields: form.fields,
      choices: form.choices,
      labels: form.labels,
      serverDraft: draft,
      serverDraftSavedAt: savedAt,
    );

    Future<void> pause(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
    }

    testWidgets('Req 24: the draft is saved once typing pauses, and on '
        "moving between steps; 'Saved' shows at the top", (tester) async {
      final (h, r) = await open(tester);
      await r.name(0, 'Asha Patel');
      expect(h.calls.savedDrafts, isEmpty);
      await pause(tester);
      expect(find.byKey(const Key('$k.saveState.saved')), findsOneWidget);
      expect(find.text('Saved'), findsOneWidget);
      final people = h.calls.savedDrafts[slug]!.draft['people']! as List;
      expect((people.single as Map)['name'], 'Asha Patel');
      // On the device at once, too (Req 23).
      expect(
        h.drafts.drafts.values.single['draft'],
        isA<Map<String, Object?>>(),
      );

      await r.type(const Key('$k.person.0.name'), 'Asha P');
      await r.next();
      await tester.pump();
      final saved = h.calls.savedDrafts[slug]!.draft['people']! as List;
      expect((saved.single as Map)['name'], 'Asha P');
      await h.finish(tester);
    });

    testWidgets('Req 24, 25: offline, the answers are kept on the device, '
        'the form says so, and Submit explains and sends nothing', (
      tester,
    ) async {
      final (h, r) = await open(tester);
      h.connectivity.online = false;
      await fillForm(r);
      await pause(tester);
      expect(find.text('Not saved yet: no connection'), findsOneWidget);
      expect(h.calls.savedDrafts, isEmpty);
      expect(h.drafts.drafts, isNotEmpty);

      await r.submit();
      expect(
        find.text(
          "You're offline. Your answers are kept; submit when you're back "
          'online.',
        ),
        findsOneWidget,
      );
      expect(h.calls.submissions, isEmpty);

      // Never queued: back online, the family submits themselves.
      h.connectivity.online = true;
      await r.submit();
      expect(h.calls.submissions, hasLength(1));
      expect(find.byKey(const Key('$k.result.submitted')), findsOneWidget);
      // Sent, so the device copy is gone (Req 23).
      expect(h.drafts.drafts, isEmpty);
      await h.finish(tester);
    });

    testWidgets('a draft survives a reload, and a double submit after it is '
        'one registration', (tester) async {
      final (h, r) = await open(tester);
      await fillForm(r);
      final submissionId =
          (h.drafts.drafts.values.single['draft']!
              as Map<String, Object?>)['submissionId'];
      await h.finish(tester);

      // The page reloads: same device, a fresh app.
      final drafts = h.drafts.drafts;
      final (h2, r2) = await open(tester);
      h2.drafts.drafts.addAll(drafts);
      h2.router.go('/e/$slug');
      await h2.settle(tester);
      h2.router.go(register);
      await h2.settle(tester);
      // Back on step 1 with both people and the group's name.
      expect(r2.progress, 'Step 1 of 6');
      expect(find.text('Patel family'), findsOneWidget);
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(const Key('$k.person.1.name')),
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        'Dev Patel',
      );
      for (var i = 0; i < 5; i++) {
        await r2.next();
      }
      await tester.tap(find.byKey(const Key('$k.submit')));
      await tester.tap(find.byKey(const Key('$k.submit')), warnIfMissed: false);
      await h2.settle(tester);
      expect(h2.calls.submissions, hasLength(1));
      expect(h2.calls.submissions.single['submissionId'], submissionId);
      await h2.finish(tester);
    });

    testWidgets("reopening restores the newer of the device's and the "
        "server's drafts", (tester) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = SignInHarness(
        signedInAs: const AuthUser(uid: 'asha', email: 'asha@example.com'),
      );
      await h.pump(tester, '/e/$slug');
      const key = 'registration:$slug:asha';
      h.drafts.drafts[key] = {
        'draft': const RegistrationDraft(
          submissionId: 'phone',
          people: [PersonEntry(name: 'Typed on the phone')],
        ).toMap(),
        'savedAt': DateTime.utc(2026, 11, 20).millisecondsSinceEpoch,
      };
      h.calls.registrationForms[slug] = withServerDraft(
        const RegistrationDraft(
          submissionId: 'laptop',
          people: [PersonEntry(name: 'Typed on the laptop')],
        ),
        DateTime.utc(2026, 11, 21),
      );
      h.router.go(register);
      await h.settle(tester);
      expect(find.text('Typed on the laptop'), findsOneWidget);
      expect(find.byKey(const Key('$k.saveState.saved')), findsOneWidget);
      await h.finish(tester);
    });
  });

  group('#244 edits, the deadline and the change log', () {
    final sat11am = DateTime.utc(2027, 7, 17, 16);
    RegistrationFormSpec editing({
      FormEditable editable = FormEditable.all,
      LocalText? contactLine,
    }) => RegistrationFormSpec(
      slug: form.slug,
      title: form.title,
      timeZone: form.timeZone,
      startDate: form.startDate,
      endDate: form.endDate,
      dateOnly: form.dateOnly,
      blocks: form.blocks,
      sections: form.sections,
      conditions: form.conditions,
      categories: form.categories,
      fields: form.fields,
      choices: form.choices,
      labels: form.labels,
      registration: const ExistingRegistration(status: 'submitted'),
      editable: editable,
      contactLine: contactLine,
      attending: [
        ChoiceSession(
          id: 'M2',
          title: 'Breakfast',
          startAt: DateTime.utc(2027, 7, 17, 13),
        ),
      ],
      current: RegistrationDraft(
        submissionId: 'edit',
        groupName: 'Patel family',
        email: 'asha@example.com',
        groupAnswers: const {'hotel': 'Hilton'},
        people: [
          PersonEntry(
            id: 'p1',
            name: 'Asha Patel',
            birthDate: '1980-03-01',
            answers: const {'diet': 'Jain'},
            arrivalAt: sat11am,
          ),
          const PersonEntry(
            id: 'p2',
            name: 'Dev Patel',
            birthDate: '2016-05-09',
            answers: {'diet': 'Veg', 'kids': true},
          ),
        ],
      ),
    );

    testWidgets('B-06: from my registration, the family changes an answer '
        'and saves; people keep their IDs', (tester) async {
      final (h, r) = await open(tester, spec: editing());
      h.calls.myRegistrations[slug] = const MyRegistrationView(
        title: 'Convention 2027',
        timeZone: 'America/Chicago',
        registration: MyRegistration(
          status: 'submitted',
          people: [MyPerson(name: 'Asha Patel')],
        ),
      );
      h.router.go('/e/$slug/registration');
      await h.settle(tester);
      expect(find.text('Change my registration'), findsOneWidget);
      await r.tap(const Key('registration.mine.change'));
      expect(h.location, register);
      // The form opens on the registration as it stands.
      expect(find.text('Patel family'), findsOneWidget);
      await r.next();
      await r.choose(0, 'diet', 'Veg');
      for (var i = 0; i < 4; i++) {
        await r.next();
      }
      expect(find.text('Save changes'), findsOneWidget);
      await r.submit();
      final sent = h.calls.updates.single;
      final people = (sent['people']! as List).cast<Map<String, Object?>>();
      expect(people.map((p) => p['id']), ['p1', 'p2']);
      expect(people.first['answers'], {'diet': 'Veg'});
      expect(h.calls.submissions, isEmpty);
      expect(find.text('Your changes are saved'), findsOneWidget);
      await h.finish(tester);
    });

    testWidgets('B-02, B-03: an arrival time is kept, and switching off '
        'breakfast opts out of it', (tester) async {
      final (h, r) = await open(tester, spec: editing());
      await r.next();
      await r.next();
      // Stay: Saturday, 11:00 AM in Chicago.
      expect(find.text('11:00 AM'), findsOneWidget);
      await r.next();
      expect(find.text("Sessions you'll attend"), findsNWidgets(2));
      await r.tap(const Key('$k.attending.0.M2'));
      await r.next();
      await r.next();
      expect(find.text('Asha Patel: Not attending'), findsOneWidget);
      await r.submit();
      final asha =
          (h.calls.updates.single['people']! as List).first
              as Map<String, Object?>;
      expect(asha['arrivalAt'], sat11am.millisecondsSinceEpoch);
      expect(asha['optOuts'], ['M2']);
      await h.finish(tester);
    });

    testWidgets('Req 32a: adding someone with no room says so, and nothing '
        'changes', (tester) async {
      final (h, r) = await open(tester, spec: editing());
      h.calls.roomFor = 2;
      await r.addPerson();
      await r.name(2, 'Meera Patel');
      await r.birthDate(2, '06/06/1982');
      await r.next();
      await r.choose(2, 'diet', 'Veg');
      for (var i = 0; i < 4; i++) {
        await r.next();
      }
      await r.submit();
      expect(
        find.text(
          "There's no room to add more people. Please contact the organizer.",
        ),
        findsOneWidget,
      );
      expect(h.calls.updates, isEmpty);
      await h.finish(tester);
    });

    testWidgets('B-13: after the deadline only the contact details can '
        'change, with how to reach the organizer', (tester) async {
      final (h, r) = await open(
        tester,
        spec: editing(
          editable: FormEditable.contact,
          contactLine: const LocalText(
            'Questions? Call Nilesh at 312-555-0123',
          ),
        ),
      );
      expect(r.progress, 'Step 1 of 2');
      expect(find.byKey(const Key('$k.contactOnly')), findsOneWidget);
      expect(
        find.text('Questions? Call Nilesh at 312-555-0123'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('$k.person.0.name')), findsNothing);
      await r.type(const Key('$k.email'), 'asha.p@example.com');
      await r.next();
      await r.submit();
      expect(
        (h.calls.updates.single['contact']! as Map)['email'],
        'asha.p@example.com',
      );
      await h.finish(tester);
    });

    testWidgets('B-13: closed to anyone not registered, with the contact '
        'line', (tester) async {
      final (h, _) = await open(tester, signedInAs: null);
      // Leave the event page, so it reads the event again.
      h.router.go('/e/another-event');
      await h.settle(tester);
      h.calls.eventPages[slug] = const PublicEvent(
        state: PublicEventState.closed,
        slug: slug,
        title: 'Convention 2027',
        timeZone: 'America/Chicago',
        mode: RegistrationMode.open,
        contactLine: LocalText('Questions? Call Nilesh at 312-555-0123'),
      );
      h.calls.registrationFormRefusals[slug] = FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Registration is closed.',
        details: const {'reason': 'closed'},
      );
      h.auth.setCurrentUser(
        const AuthUser(uid: 'late', email: 'late@example.com'),
      );
      h.router.go(register);
      await h.settle(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('$k.closed')), findsOneWidget);
      expect(
        find.text('Questions? Call Nilesh at 312-555-0123'),
        findsOneWidget,
      );
      await h.finish(tester);
    });
  });

  group('#246 waivers and consent', () {
    const parkWaiver = Waiver(
      id: 'park',
      title: LocalText('Park waiver'),
      text: LocalText('[PLACEHOLDER: the park waiver text]'),
      appliesTo: WaiverAppliesTo.session('park'),
      required: true,
    );
    final waiverForm = RegistrationFormSpec(
      slug: slug,
      title: 'Convention 2027',
      timeZone: 'America/Chicago',
      startDate: DateTime.utc(2027, 7, 16),
      endDate: DateTime.utc(2027, 7, 18),
      dateOnly: true,
      blocks: const {
        RegistrationBlock.people,
        RegistrationBlock.sessionChoices,
        RegistrationBlock.waivers,
        RegistrationBlock.contact,
      },
      categories: const [
        EventCategory(id: 'child', name: 'Child', maxAge: 17, isChild: true),
        EventCategory(id: 'adult', name: 'Adult', minAge: 18),
      ],
      choices: [
        [
          ChoiceSession(
            id: 'park',
            title: 'Water park',
            startAt: DateTime.utc(2027, 7, 17, 15),
          ),
        ],
      ],
      waivers: const [parkWaiver],
    );

    testWidgets('W-05, Z-03: the contact accepts the park waiver for each '
        'person going, as guardian for a child; Submit waits for it; consent '
        'is asked once', (tester) async {
      final (h, r) = await open(tester, spec: waiverForm);
      expect(r.progress, 'Step 1 of 5');
      await r.name(0, 'Asha Patel');
      await r.birthDate(0, '03/01/1980');
      await r.addPerson();
      await r.name(1, 'Dev Patel');
      await r.birthDate(1, '05/09/2016');
      await r.next();
      await r.session(0, 'park');
      await r.session(1, 'park');
      await r.next();

      expect(r.progress, 'Step 3 of 5');
      expect(find.text('Park waiver'), findsOneWidget);
      expect(find.text('Required to register'), findsOneWidget);
      expect(find.text('I accept for Asha Patel'), findsOneWidget);
      expect(
        find.text("I accept as Dev Patel's parent or guardian"),
        findsOneWidget,
      );
      // The text is behind "Read the waiver".
      expect(find.text('[PLACEHOLDER: the park waiver text]'), findsNothing);
      await r.tap(const Key('$k.waiver.park.read'));
      expect(find.text('[PLACEHOLDER: the park waiver text]'), findsOneWidget);
      await r.acceptWaiver('park', 0);
      await r.next();

      expect(r.progress, 'Step 4 of 5');
      expect(find.text('Announcements'), findsOneWidget);
      await r.tap(const Key('$k.consent.email'));
      await r.next();
      await r.submit();
      // Dev has not accepted: back to the waivers step, nothing sent.
      expect(h.calls.submissions, isEmpty);
      expect(r.progress, 'Step 3 of 5');
      expect(find.text('Please accept this to register.'), findsOneWidget);
      await r.acceptWaiver('park', 1);
      await r.next();
      await r.next();
      expect(find.text('Asha Patel: Park waiver'), findsOneWidget);
      expect(find.text('Accepted'), findsNWidgets(2));
      await r.submit();

      final sent = h.calls.submissions.single;
      final people = (sent['people']! as List).cast<Map<String, Object?>>();
      expect(people.map((p) => p['acceptWaivers']), [
        ['park'],
        ['park'],
      ]);
      expect(sent['consent'], {'email': true, 'sms': false});
      await h.finish(tester);
    });

    for (final locale in [null, const Locale('gu')]) {
      testWidgets('Req 71: the waivers step fits a 320 px phone at 200% text '
          'in dark mode (${locale?.languageCode ?? 'en'})', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final (h, r) = await open(
          tester,
          spec: waiverForm,
          size: const Size(320, 3200),
          dark: true,
          locale: locale,
        );
        await r.addPerson();
        await r.next();
        await r.session(0, 'park');
        await r.session(1, 'park');
        await r.next();
        await r.tap(const Key('$k.waiver.park.read'));
        expect(tester.takeException(), isNull, reason: 'waivers');
        await r.next();
        expect(tester.takeException(), isNull, reason: 'contact and consent');
        await r.next();
        await r.submit();
        expect(tester.takeException(), isNull, reason: 'problems shown');
        await h.finish(tester);
      });
    }

    testWidgets('Z-02 (#247): photos and videos are asked per person, a '
        'guardian answering for a child, and left unanswered until chosen', (
      tester,
    ) async {
      final (h, r) = await open(tester, spec: waiverForm);
      await r.name(0, 'Asha Patel');
      await r.birthDate(0, '03/01/1980');
      await r.addPerson();
      await r.name(1, 'Dev Patel');
      await r.birthDate(1, '05/09/2016');
      await r.addPerson();
      await r.name(2, 'Jaya Patel');
      await r.birthDate(2, '02/02/1950');
      expect(find.text('Photos and videos'), findsNWidgets(3));
      await r.tap(const Key('$k.person.0.photo.yes'));
      await r.tap(const Key('$k.person.1.photo.no'));
      for (var i = 0; i < 4; i++) {
        await r.next();
      }
      expect(r.progress, 'Step 5 of 5');
      expect(find.text('Dev Patel: Photos and videos'), findsOneWidget);
      await r.submit();
      final people = (h.calls.submissions.single['people']! as List)
          .cast<Map<String, Object?>>();
      expect(people.map((p) => p['photoConsent']), [true, false, null]);
      await h.finish(tester);
    });

    testWidgets('someone not signed up for the session is asked nothing', (
      tester,
    ) async {
      final (h, r) = await open(tester, spec: waiverForm);
      await r.name(0, 'Jaya Shah');
      await r.birthDate(0, '02/02/1950');
      await r.next();
      await r.next();
      expect(r.progress, 'Step 3 of 5');
      expect(
        find.text('None of the waivers apply to the people on this form.'),
        findsOneWidget,
      );
      await h.finish(tester);
    });

    testWidgets('W-06: from my registration, the family accepts a waiver '
        'they skipped, even after the deadline', (tester) async {
      final (h, r) = await open(tester);
      h.calls.myRegistrations[slug] = MyRegistrationView(
        title: 'Convention 2027',
        timeZone: 'America/Chicago',
        deadline: DateTime.utc(2026, 1, 1),
        registration: MyRegistration(
          status: 'submitted',
          submittedAt: DateTime.utc(2026, 12, 1, 18),
          people: const [
            MyPerson(id: 'p1', name: 'Asha Patel', categoryId: 'adult'),
            MyPerson(
              id: 'p2',
              name: 'Dev Patel',
              categoryId: 'child',
              isChild: true,
              missingWaivers: ['park'],
            ),
          ],
        ),
        waivers: const [
          Waiver(
            id: 'park',
            title: LocalText('Park waiver'),
            text: LocalText('[PLACEHOLDER]'),
            appliesTo: WaiverAppliesTo.session('park'),
          ),
        ],
      );
      h.router.go('/e/$slug/registration');
      await h.settle(tester);
      expect(find.text('Waivers to accept'), findsOneWidget);
      expect(find.text('I accept for Asha Patel'), findsNothing);
      await r.tap(const Key('registration.mine.acceptWaivers'));
      expect(find.text('Tick at least one to accept.'), findsOneWidget);
      expect(h.calls.acceptedWaivers, isEmpty);
      await r.tap(const Key('registration.mine.waiver.park.accept.1'));
      await r.tap(const Key('registration.mine.acceptWaivers'));
      expect(h.calls.acceptedWaivers, ['p2/park']);
      expect(find.text('Thank you. The waivers are accepted.'), findsOneWidget);
      await h.finish(tester);
    });
  });

  group('#248 waitlist offers', () {
    MyRegistrationView waitlisted({DateTime? offerUntil}) => MyRegistrationView(
      title: 'Convention 2027',
      timeZone: 'America/Chicago',
      labels: const {
        'group': {'one': 'Family', 'other': 'Families'},
      },
      registration: MyRegistration(
        status: 'waitlisted',
        waitlistPosition: 1,
        submittedAt: DateTime.utc(2026, 12, 1, 18),
        groupName: 'Patel family',
        offerExpiresAt: offerUntil,
        people: const [
          MyPerson(name: 'Asha Patel', categoryId: 'adult'),
          MyPerson(name: 'Dev Patel', categoryId: 'child'),
        ],
      ),
    );
    final until = DateTime.now().add(const Duration(days: 2));

    testWidgets('User Story 10: a full event waitlists the family, a '
        'cancellation offers the place, and the family accepts', (
      tester,
    ) async {
      final (h, r) = await open(tester);
      h.calls.nextSubmitResult = const SubmitResult(
        registrationId: 'r9',
        status: 'waitlisted',
        waitlistPosition: 1,
      );
      await fillForm(r);
      await r.submit();
      expect(find.text("You're on the waitlist, number 1"), findsOneWidget);
      // Someone cancels: the server offers the family the place.
      h.calls.myRegistrations[slug] = waitlisted(offerUntil: until);
      await r.tap(const Key('$k.result.mine'));
      expect(find.byKey(const Key('registration.mine.offer')), findsOneWidget);
      expect(
        find.textContaining('A place is available for your family until '),
        findsOneWidget,
      );
      await r.tap(const Key('registration.mine.offer.accept'));
      expect(h.calls.offerAnswers, [true]);
      expect(
        find.text("You're in. We've emailed your confirmation."),
        findsOneWidget,
      );
      await h.finish(tester);
    });

    testWidgets('No thanks asks first, then gives the place up', (
      tester,
    ) async {
      final (h, r) = await open(tester);
      h.calls.myRegistrations[slug] = waitlisted(offerUntil: until);
      h.router.go('/e/$slug/registration');
      await h.settle(tester);
      await r.tap(const Key('registration.mine.offer.decline'));
      expect(find.text('Give up this place?'), findsOneWidget);
      await r.tap(const Key('registration.mine.offer.keep'));
      expect(h.calls.offerAnswers, isEmpty);
      await r.tap(const Key('registration.mine.offer.decline'));
      await r.tap(const Key('registration.mine.offer.declineConfirm'));
      expect(h.calls.offerAnswers, [false]);
      expect(find.text("You've come off the waitlist."), findsOneWidget);
      await h.finish(tester);
    });

    testWidgets('an offer that ran out says so; without one there is no card', (
      tester,
    ) async {
      final (h, r) = await open(tester);
      h.calls.myRegistrations[slug] = waitlisted(offerUntil: until);
      h.calls.offerRefusal = 'expired';
      h.router.go('/e/$slug/registration');
      await h.settle(tester);
      // Meanwhile the server expired it; the refresh drops the card.
      h.calls.myRegistrations[slug] = waitlisted();
      await r.tap(const Key('registration.mine.offer.accept'));
      expect(
        find.text("This offer has expired. You're still on the waitlist."),
        findsOneWidget,
      );
      expect(find.byKey(const Key('registration.mine.offer')), findsNothing);
      await h.finish(tester);
    });

    testWidgets('Req 71: the offer fits a 320 px phone at 200% text in dark '
        'mode', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (h, _) = await open(
        tester,
        size: const Size(320, 2400),
        dark: true,
      );
      h.calls.myRegistrations[slug] = waitlisted(offerUntil: until);
      h.router.go('/e/$slug/registration');
      await h.settle(tester);
      expect(find.byKey(const Key('registration.mine.offer')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await h.finish(tester);
    });
  });

  group('#249 complete your registration', () {
    testWidgets('Req 5: the link opens the group the organizer added, to '
        'check and send as a new registration', (tester) async {
      final (h, r) = await open(tester);
      h.calls.completionForms['r9'] = RegistrationFormSpec(
        slug: slug,
        title: 'Convention 2027',
        timeZone: 'America/Chicago',
        startDate: DateTime.utc(2027, 7, 16),
        blocks: const {RegistrationBlock.people, RegistrationBlock.contact},
        categories: const [
          EventCategory(id: 'child', name: 'Child', maxAge: 17, isChild: true),
          EventCategory(id: 'adult', name: 'Adult', minAge: 18),
        ],
        completing: true,
        current: const RegistrationDraft(
          submissionId: 'edit',
          people: [
            PersonEntry(id: 'nita', name: 'Nita Shah', birthDate: '1978-04-04'),
            PersonEntry(
              id: 'rohan',
              name: 'Rohan Shah',
              birthDate: '2014-06-06',
            ),
          ],
        ),
      );
      h.router.go('$register?complete=r9');
      await h.settle(tester);
      // The organizer's people are there to check, as a new registration.
      expect(find.text('Nita Shah'), findsWidgets);
      expect(find.text('Rohan Shah'), findsWidgets);
      expect(find.byKey(const Key('$k.saveState.saved')), findsNothing);
      await r.next();
      await r.next();
      await r.submit();
      final sent = h.calls.submissions.single;
      expect(sent['completeRegistrationId'], 'r9');
      final people = (sent['people']! as List).cast<Map<String, Object?>>();
      expect(people.map((p) => p['id']), ['nita', 'rohan']);
      expect(sent['submissionId'], isNot('edit'));
      await h.finish(tester);
    });

    testWidgets('a link opened with another email says so', (tester) async {
      final (h, _) = await open(tester);
      h.router.go('$register?complete=someone-elses');
      await h.settle(tester);
      expect(find.byKey(const Key('$k.completionEmail')), findsOneWidget);
      expect(
        find.text('Sign in with the email this link was sent to'),
        findsOneWidget,
      );
      await h.finish(tester);
    });
  });

  group('reaching my registration (Spec #233 Req 9)', () {
    const asha = AuthUser(uid: 'asha', email: 'asha@example.com');
    MyRegistrationView withStatus(String status) => MyRegistrationView(
      title: 'Convention 2027',
      timeZone: 'America/Chicago',
      labels: form.labels,
      registration: MyRegistration(status: status, groupName: 'Patel family'),
    );

    /// The event page, signed out, then signing in with [registration].
    Future<(SignInHarness, RegistrationRobot)> signInOnPage(
      WidgetTester tester,
      MyRegistrationView? registration,
    ) async {
      final (h, r) = await open(tester, signedInAs: null);
      if (registration != null) h.calls.myRegistrations[slug] = registration;
      h.auth.setCurrentUser(asha);
      await h.settle(tester);
      expect(h.location, '/e/$slug');
      return (h, r);
    }

    testWidgets('signed in and registered, the event page offers See my '
        'registration instead of Register, and Back returns to it', (
      tester,
    ) async {
      final (h, r) = await signInOnPage(tester, withStatus('submitted'));
      expect(find.byKey(const Key('events.page.register')), findsNothing);
      expect(find.text('See my registration'), findsOneWidget);
      await r.tap(const Key('events.page.myRegistration'));
      // Pushed on top of the event page.
      expect(find.text('Change my registration'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await h.settle(tester);
      expect(h.location, '/e/$slug');
      expect(find.byKey(const Key('events.page.title')), findsOneWidget);
    });

    testWidgets('Back to the event opens the event in the app once they '
        'are a member, else the public page', (tester) async {
      final (h, r) = await signInOnPage(tester, withStatus('waitlisted'));
      // Waiting: not a member yet, so the public page.
      h.router.go('/e/$slug/registration');
      await h.settle(tester);
      await r.tap(const Key('registration.mine.back'));
      expect(h.location, '/e/$slug');
      // The offer accepted: the event is now one of theirs.
      h.myEvents.add(
        const EventModel(
          id: 'e1',
          title: 'Convention 2027',
          creatorId: 'owner',
          settings: {
            'registration': {'slug': slug},
          },
        ),
      );
      h.router.go('/e/$slug/registration');
      await h.settle(tester);
      await r.tap(const Key('registration.mine.back'));
      expect(h.location, '/dashboard/event/e1');
      // Close the app here, so what the event's screen tears down runs now.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
    });

    testWidgets('with no registration it still offers Register', (
      tester,
    ) async {
      // The harness's default: nothing registered.
      await signInOnPage(tester, null);
      expect(find.byKey(const Key('events.page.register')), findsOneWidget);
      expect(find.byKey(const Key('events.page.myRegistration')), findsNothing);
    });

    testWidgets('with a cancelled registration it still offers Register', (
      tester,
    ) async {
      await signInOnPage(tester, withStatus('cancelled'));
      expect(find.byKey(const Key('events.page.register')), findsOneWidget);
      expect(find.byKey(const Key('events.page.myRegistration')), findsNothing);
    });

    testWidgets('submitting refreshes the page underneath, so it offers See '
        'my registration', (tester) async {
      final (h, r) = await open(tester);
      // Signed in on the page, then the form (open's default); now sent.
      h.calls.myRegistrations[slug] = withStatus('submitted');
      await fillForm(r);
      await r.submit();
      h.router.go('/e/$slug');
      await h.settle(tester);
      expect(
        find.byKey(const Key('events.page.myRegistration')),
        findsOneWidget,
      );
    });
  });

  group('#251 linked adults', () {
    const mine = 'registration.mine';
    const asha = LinkedAdult(
      uid: 'asha',
      name: 'Asha Patel',
      contact: true,
      you: true,
    );

    /// The Patels' registration as Asha, the contact, sees it: Meera, an
    /// adult with no account yet, may be invited.
    MyRegistrationView asContact({
      PersonInvite? invite,
      List<LinkedAdult> adults = const [asha],
    }) => MyRegistrationView(
      title: 'Convention 2027',
      timeZone: 'America/Chicago',
      labels: form.labels,
      registration: MyRegistration(
        status: 'submitted',
        groupName: 'Patel family',
        adults: adults,
        people: [
          const MyPerson(id: 'p1', name: 'Asha Patel', linked: true),
          MyPerson(
            id: 'p3',
            name: 'Meera Patel',
            invitable: true,
            invite: invite,
          ),
          const MyPerson(id: 'p2', name: 'Dev Patel', isChild: true),
        ],
      ),
    );

    Future<void> openMine(SignInHarness h, WidgetTester tester) async {
      h.router.go('/e/$slug/registration');
      await h.settle(tester);
    }

    testWidgets('L-05, N-02 (Req 43, 44): the contact invites Meera by '
        'email; she accepts the link, changes the registration and sees '
        'only her own group', (tester) async {
      final (h, r) = await open(tester);
      h.calls.myRegistrations[slug] = asContact();
      await openMine(h, tester);
      // Only the adult with no account may be invited; Dev is a child.
      expect(find.byKey(const Key('$mine.invite.p3')), findsOneWidget);
      expect(find.byKey(const Key('$mine.invite.p2')), findsNothing);
      expect(find.byKey(const Key('$mine.adult.asha.contact')), findsOneWidget);
      expect(find.text('Not invited yet'), findsOneWidget);
      await r.tap(const Key('$mine.invite.p3.open'));
      expect(find.text('Invite Meera Patel'), findsOneWidget);
      await r.type(const Key('$mine.inviteSheet.email'), 'meera@example.com');
      await r.tap(const Key('$mine.inviteSheet.send'));
      final sent = h.calls.adultInvites.single;
      expect(sent.participantId, 'p3');
      expect(sent.email, 'meera@example.com');
      expect(sent.phone, isNull);
      expect(find.text('Invite sent to meera@example.com'), findsOneWidget);
      // CrewPoint emails it; nothing is shared from the phone.
      expect(h.shares.shared, isEmpty);

      // Meera opens the emailed link, signed in with that email.
      h.auth.setCurrentUser(
        const AuthUser(
          uid: 'meera',
          email: 'meera@example.com',
          emailVerified: true,
        ),
      );
      h.calls.groupInvites['inv-1'] = 'Patel family';
      h.calls.viewAfterAccept['inv-1'] = MyRegistrationView(
        title: 'Convention 2027',
        timeZone: 'America/Chicago',
        labels: form.labels,
        registration: const MyRegistration(
          status: 'submitted',
          groupName: 'Patel family',
          isContact: false,
          adults: [
            LinkedAdult(uid: 'asha', name: 'Asha Patel', contact: true),
            LinkedAdult(uid: 'meera', name: 'Meera Patel', you: true),
          ],
          people: [
            MyPerson(id: 'p1', name: 'Asha Patel', linked: true),
            MyPerson(id: 'p3', name: 'Meera Patel', linked: true),
            MyPerson(id: 'p2', name: 'Dev Patel', isChild: true),
          ],
        ),
      );
      h.router.go('/e/$slug/registration?invite=inv-1');
      await h.settle(tester);
      expect(h.calls.acceptedInvites, ['inv-1']);
      // The address drops the invite, so a reload doesn't accept again.
      expect(h.location, '/e/$slug/registration');
      expect(find.text("You're linked to Patel family"), findsOneWidget);
      expect(find.text('Meera Patel (you)'), findsOneWidget);
      // Only the contact changes who is linked.
      expect(find.byKey(const Key('$mine.adult.asha.menu')), findsNothing);
      // Her own group, and no one else's.
      expect(find.text('Dev Patel'), findsOneWidget);
      expect(find.textContaining('Shah'), findsNothing);

      // She changes the registration, as the contact could.
      h.calls.registrationForms[slug] = RegistrationFormSpec(
        slug: slug,
        title: 'Convention 2027',
        timeZone: 'America/Chicago',
        startDate: DateTime.utc(2027, 7, 16),
        blocks: const {RegistrationBlock.people, RegistrationBlock.contact},
        categories: form.categories,
        registration: const ExistingRegistration(status: 'submitted'),
        current: const RegistrationDraft(
          submissionId: 'edit',
          groupName: 'Patel family',
          email: 'asha@example.com',
          phone: '312 555 0100',
          people: [
            PersonEntry(id: 'p1', name: 'Asha Patel', birthDate: '1980-03-01'),
            PersonEntry(id: 'p3', name: 'Meera Patel', birthDate: '1984-02-02'),
            PersonEntry(id: 'p2', name: 'Dev Patel', birthDate: '2016-05-09'),
          ],
        ),
      );
      await r.tap(const Key('$mine.change'));
      expect(h.location, register);
      await r.next();
      await r.next();
      await r.submit();
      final people = (h.calls.updates.single['people']! as List)
          .cast<Map<String, Object?>>();
      expect(people.map((p) => p['id']), ['p1', 'p3', 'p2']);
      await h.finish(tester);
    });

    testWidgets('Req 43: a phone invite is shared from the inviter\'s own '
        'phone, with the link', (tester) async {
      final (h, r) = await open(tester);
      h.calls.myRegistrations[slug] = asContact();
      await openMine(h, tester);
      await r.tap(const Key('$mine.invite.p3.open'));
      await r.tap(const Key('$mine.inviteSheet.byPhone'));
      // A number that can't be one is refused before anything is sent.
      await r.type(const Key('$mine.inviteSheet.phone'), '12');
      await r.tap(const Key('$mine.inviteSheet.send'));
      expect(
        find.text('Enter a mobile number, such as 312 555 0100.'),
        findsOneWidget,
      );
      expect(h.calls.adultInvites, isEmpty);
      await r.type(const Key('$mine.inviteSheet.phone'), '312 555 0101');
      await r.tap(const Key('$mine.inviteSheet.send'));
      // Read in the event's country (Chicago, so the US).
      expect(h.calls.adultInvites.single.phone, '+13125550101');
      final shared = h.shares.shared.single;
      expect(
        shared.text,
        'Join our registration for Convention 2027: '
        'https://crewpoint-dev.web.app/e/$slug/registration?invite=inv-1',
      );
      expect(find.text('Invite link made. It works for 14 days.'), findsOne);
      await h.finish(tester);
    });

    testWidgets('Req 45: a waiting invite shows where it went and until '
        'when, an expired one says so, and both can be resent', (tester) async {
      final (h, r) = await open(tester);
      h.calls.myRegistrations[slug] = asContact(
        invite: PersonInvite(
          method: 'phone',
          sentTo: '+13125550101',
          expiresAt: DateTime.utc(2026, 12, 13, 18),
        ),
      );
      await openMine(h, tester);
      expect(
        find.text('Invited at +13125550101, until Dec 13, 2026'),
        findsOneWidget,
      );
      await r.tap(const Key('$mine.invite.p3.open'));
      // Resending starts from the earlier invite.
      expect(find.byKey(const Key('$mine.inviteSheet.phone')), findsOneWidget);
      expect(find.text('+13125550101'), findsWidgets);
      await h.finish(tester);

      final (h2, _) = await open(tester);
      h2.calls.myRegistrations[slug] = asContact(
        invite: const PersonInvite(
          method: 'email',
          sentTo: 'meera@example.com',
          expired: true,
        ),
      );
      await openMine(h2, tester);
      expect(find.text('The invite has expired'), findsOneWidget);
      expect(find.text('Resend'), findsOneWidget);
      await h2.finish(tester);
    });

    testWidgets('Req 46: the contact hands the role over and removes an '
        'adult, each asked first', (tester) async {
      final (h, r) = await open(tester);
      h.calls.myRegistrations[slug] = asContact(
        adults: const [
          asha,
          LinkedAdult(uid: 'meera', name: 'Meera Patel'),
        ],
      );
      await openMine(h, tester);
      await r.tap(const Key('$mine.adult.meera.menu'));
      await r.tap(const Key('$mine.adult.meera.makeContact'));
      expect(find.text('Make Meera Patel the contact?'), findsOneWidget);
      await r.tap(const Key('$mine.adult.cancel'));
      expect(h.calls.newContacts, isEmpty);
      await r.tap(const Key('$mine.adult.meera.menu'));
      await r.tap(const Key('$mine.adult.meera.makeContact'));
      await r.tap(const Key('$mine.adult.makeContactConfirm'));
      expect(h.calls.newContacts, ['meera']);
      expect(find.text('Meera Patel is now the contact'), findsOneWidget);

      await r.tap(const Key('$mine.adult.meera.menu'));
      await r.tap(const Key('$mine.adult.meera.remove'));
      expect(find.text('Remove Meera Patel?'), findsOneWidget);
      await r.tap(const Key('$mine.adult.removeConfirm'));
      expect(h.calls.removedAdults, ['meera']);
      expect(find.text('Meera Patel was removed'), findsOneWidget);
      await h.finish(tester);
    });

    testWidgets('an invite opened with another account says so and offers '
        'another account; a used one says so too', (tester) async {
      final (h, r) = await open(tester);
      h.calls.acceptRefusal = 'inviteWrongAccount';
      h.router.go('/e/$slug/registration?invite=inv-9');
      await h.settle(tester);
      expect(
        find.text(
          'Sign in with the email or phone number this invite was sent to.',
        ),
        findsOneWidget,
      );
      await r.tap(const Key('registration.acceptInvite.anotherAccount'));
      // Signed out, the gate offers sign-in, back to the same link.
      expect(find.byKey(const Key('registration.gate.signIn')), findsOneWidget);
      expect(h.location, '/e/$slug/registration?invite=inv-9');
      await h.finish(tester);

      final (h2, _) = await open(tester);
      h2.calls.acceptRefusal = 'inviteUsed';
      h2.router.go('/e/$slug/registration?invite=inv-9');
      await h2.settle(tester);
      expect(
        find.text('This invite has already been used. Ask for a new one.'),
        findsOneWidget,
      );
      await h2.finish(tester);
    });

    testWidgets('Req 71: the adults and the invite sheet fit a 320 px phone '
        'at 200% text in dark mode, in Gujarati', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (h, r) = await open(
        tester,
        size: const Size(320, 4000),
        dark: true,
        locale: const Locale('gu'),
      );
      h.calls.myRegistrations[slug] = asContact(
        adults: const [
          asha,
          LinkedAdult(uid: 'meera', name: 'Meera Patel'),
        ],
      );
      await openMine(h, tester);
      expect(find.text('જોડાયેલ પુખ્તો'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await r.tap(const Key('$mine.invite.p3.open'));
      expect(find.byKey(const Key('$mine.inviteSheet')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await h.finish(tester);
    });
  });
}
