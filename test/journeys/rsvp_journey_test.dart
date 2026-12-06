import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart';

import '../harness/sign_in_harness.dart';
import '../robots/rsvp_robot.dart';

/// #252 (Spec #233 Req 13, 13a, 47-49; User Story 6; WE-01, PA-02,
/// GAP-WED-13): a guest with no account and no app opens their party's
/// personal link, answers Yes, Maybe and No, adds a plus-one with no name
/// yet and a meal for each guest, and saves; answers can be changed until
/// the deadline. The server's side is in
/// `functions/test/registration/rsvpLinks.test.ts`.
void main() {
  const k = RsvpRobot.k;
  const token = 'Tok3nTok3nTok3nTok3n12';

  Map<String, Object?> view({
    String state = 'open',
    int extraGuests = 1,
    List<Map<String, Object?>>? guests,
  }) => {
    'state': state,
    'title': 'Asha & Ravi',
    'timeZone': 'America/Chicago',
    'startDate': DateTime.utc(2027, 5, 1).millisecondsSinceEpoch,
    'dateOnly': true,
    'deadline': DateTime.utc(2027, 4, 1, 5).millisecondsSinceEpoch,
    'contactLine': {'en': 'Questions? Call Asha on 555 0100.'},
    'groupName': 'Shah',
    'extraGuests': extraGuests,
    'guests':
        guests ??
        [
          {'id': 'anil', 'name': 'Anil'},
          {'id': 'mira', 'name': 'Mira'},
          {'id': 'dev', 'name': 'Dev'},
        ],
    'fields': [
      {
        'id': 'meal',
        'label': 'Meal',
        'type': 'singleChoice',
        'options': ['Veg', 'Chicken'],
        'required': true,
      },
      {
        'id': 'side',
        'label': 'Side',
        'type': 'singleChoice',
        'options': ['Bride', 'Groom'],
        'scope': 'group',
      },
    ],
  };

  Future<(SignInHarness, RsvpRobot)> open(
    WidgetTester tester, {
    Map<String, Object?>? data,
    Size size = const Size(400, 2400),
    bool dark = false,
    Locale? locale,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // Signed out, and never through onboarding: the link needs neither.
    final h = SignInHarness(onboarded: false);
    h.calls.rsvpViews[token] = RsvpView.fromMap(data ?? view());
    await h.pump(tester, '/r/$token', dark: dark, locale: locale);
    return (h, RsvpRobot(tester, h));
  }

  testWidgets('every card has room inside its border', (tester) async {
    final (_, r) = await open(tester);
    await r.answer('anil', 'yes');
    await r.addExtra();
    for (final key in ['$k.header', '$k.guest.anil', '$k.extra.0']) {
      final card = tester.widget<CpCard>(find.byKey(Key(key)));
      expect(card.padding, isNotNull, reason: key);
    }
  });

  testWidgets('WE-01 PA-02: Yes, Maybe, a plus-one and a declined guest, '
      'with no account', (tester) async {
    final (h, r) = await open(tester);
    expect(h.location, '/r/$token');
    expect(find.text('Asha & Ravi'), findsOneWidget);
    expect(find.text('Invitation for Shah'), findsOneWidget);

    await r.answer('anil', 'yes');
    await r.choose('anil', 'meal', 'Veg');
    await r.answer('mira', 'maybe');
    await r.answer('dev', 'no');
    // Only someone coming brings a guest; with one, no need to ask whose.
    await r.addExtra();
    await r.chooseForExtra(0, 'meal', 'Chicken');
    await r.chooseForGroup('side', 'Bride');
    // The add button goes once the allowance is used.
    expect(find.byKey(const Key('$k.extras.add')), findsNothing);
    await r.save();

    expect(h.calls.rsvpSaves.single, {
      'token': token,
      'answers': {'anil': 'yes', 'mira': 'maybe', 'dev': 'no'},
      'people': {
        'anil': {'meal': 'Veg'},
        'mira': <String, Object?>{},
      },
      'extras': [
        {
          'name': 'Guest of Anil',
          'guestOf': 'anil',
          'answers': {'meal': 'Chicken'},
        },
      ],
      'groupAnswers': {'side': 'Bride'},
    });
    expect(find.byKey(const Key('$k.saved')), findsOneWidget);
    expect(find.text('2 coming, 1 maybe'), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('answers can change: a guest no longer coming takes their '
      'guest with them', (tester) async {
    final (h, r) = await open(
      tester,
      data: view(
        guests: [
          {
            'id': 'anil',
            'name': 'Anil',
            'answer': 'yes',
            'answers': {'meal': 'Veg'},
          },
          {'id': 'mira', 'name': 'Mira', 'answer': 'no'},
          {
            'id': 'x1',
            'name': 'Ravi',
            'guestOf': 'anil',
            'answer': 'yes',
            'answers': {'meal': 'Veg'},
          },
        ],
      ),
    );
    expect(find.byKey(const Key('$k.extra.0')), findsOneWidget);
    // It asks first; keeping the answer keeps the guest.
    await r.answer('anil', 'no');
    expect(find.text("Remove Anil's guests?"), findsOneWidget);
    expect(
      find.text("Anil's extra guest is removed if Anil isn't coming."),
      findsOneWidget,
    );
    await r.tap(const Key('$k.dropExtras.keep'));
    expect(find.byKey(const Key('$k.extra.0')), findsOneWidget);
    await r.answer('anil', 'no');
    await r.tap(const Key('$k.dropExtras.confirm'));
    expect(find.byKey(const Key('$k.extra.0')), findsNothing);
    await r.save();
    expect(h.calls.rsvpSaves.single['answers'], {'anil': 'no', 'mira': 'no'});
    expect(h.calls.rsvpSaves.single['extras'], isEmpty);
    await h.finish(tester);
  });

  testWidgets('Req 21: a guest saying Yes must answer required questions; '
      'nothing is sent until they do', (tester) async {
    final (h, r) = await open(tester);
    await r.answer('anil', 'yes');
    await r.save();
    expect(find.text('1 answer needs checking.'), findsOneWidget);
    expect(find.text('Choose an answer.'), findsOneWidget);
    expect(h.calls.rsvpSaves, isEmpty);
    await r.choose('anil', 'meal', 'Veg');
    await r.save();
    expect(h.calls.rsvpSaves, hasLength(1));
    await h.finish(tester);
  });

  testWidgets('Req 13a: a wrong or turned-off link says only that the '
      'invitation is no longer valid', (tester) async {
    final h = SignInHarness(onboarded: false);
    await h.pump(tester, '/r/AAAAAAAAAAAAAAAAAAAAAA');
    expect(find.byKey(const Key('$k.invalid')), findsOneWidget);
    expect(find.text('This invitation is no longer valid'), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('Req 13a: too many saves asks to try again in a few minutes', (
    tester,
  ) async {
    final (h, r) = await open(tester);
    h.calls.rsvpRefusal = 'rateLimited';
    await r.answer('dev', 'no');
    await r.save();
    expect(find.text('Please try again in a few minutes.'), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('Req 47: past the deadline the answers show without changing, '
      'with the organizer\'s contact line', (tester) async {
    final (h, _) = await open(
      tester,
      data: view(
        state: 'closed',
        guests: [
          {'id': 'anil', 'name': 'Anil', 'answer': 'yes'},
          {'id': 'mira', 'name': 'Mira'},
        ],
      ),
    );
    expect(find.byKey(const Key('$k.closed')), findsOneWidget);
    expect(find.text('Questions? Call Asha on 555 0100.'), findsOneWidget);
    expect(find.byKey(const Key('$k.guest.anil.answer')), findsOneWidget);
    expect(find.text('Not answered'), findsOneWidget);
    expect(find.byKey(const Key('$k.save')), findsNothing);
    await h.finish(tester);
  });

  testWidgets('a draft event shows only that it is not open yet', (
    tester,
  ) async {
    final (h, _) = await open(tester, data: {'state': 'notOpen'});
    expect(find.byKey(const Key('$k.notOpen')), findsOneWidget);
    await h.finish(tester);
  });

  testWidgets('Spec #233 Req 58: in Gujarati the questions and choices show '
      'as the organizer typed them in Gujarati', (tester) async {
    final data = view();
    final fields = data['fields']! as List<Map<String, Object?>>;
    fields[0]['gu'] = {
      'label': 'ભોજન',
      'options': ['શાકાહારી'],
    };
    final (h, r) = await open(tester, data: data, locale: const Locale('gu'));
    await r.answer('anil', 'yes');
    expect(find.textContaining('ભોજન', findRichText: true), findsWidgets);
    expect(find.textContaining('Meal', findRichText: true), findsNothing);
    expect(find.text('શાકાહારી'), findsWidgets);
    // No Gujarati typed for this choice or question: the English shows.
    expect(find.text('Chicken'), findsWidgets);
    expect(find.textContaining('Side', findRichText: true), findsOneWidget);
    await h.finish(tester);
  });

  for (final locale in [null, const Locale('gu')]) {
    testWidgets('Req 71: fits a 320 px phone at 200% text in dark mode '
        '(${locale?.languageCode ?? 'en'})', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final (h, r) = await open(
        tester,
        size: const Size(320, 4000),
        dark: true,
        locale: locale,
      );
      await r.answer('anil', 'yes');
      await r.addExtra();
      await r.save();
      expect(tester.takeException(), isNull);
      await h.finish(tester);
    });
  }
}
