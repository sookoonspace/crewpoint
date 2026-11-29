import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/registration/domain/committee.dart';
import 'package:crewpoint_app/app/features/registration/domain/duplicates.dart';

import '../harness/fake_qr.dart';
import '../harness/roles_harness.dart';
import '../robots/roles_robot.dart';

/// #250 (Spec #233 Req 39-41, 65; B-11): People's Possible duplicates
/// filter, the pairs, and the side-by-side merge screen: which to keep,
/// which people are the same, Merge and Not a duplicate. The server side is
/// in `functions/test/registration/duplicateFlags.test.ts`.
void main() {
  late RolesHarness harness;
  const e = 'events/${RolesHarness.eventId}';
  const base = '/dashboard/event/${RolesHarness.eventId}';
  const k = 'registration.duplicates';
  const pairId = 'r1__r2';

  DuplicatePair pair() => DuplicatePair(
    pairId: pairId,
    a: DuplicateSide(
      registrationId: 'r1',
      status: 'submitted',
      groupName: 'Patels',
      contactName: 'Ramesh Patel',
      submittedAt: DateTime.utc(2027, 2, 1, 18),
      people: const [
        DuplicatePerson(id: 'a1', name: 'Ramesh Patel', categoryId: 'adult'),
        DuplicatePerson(id: 'a2', name: 'Kamla Patel', categoryId: 'adult'),
      ],
    ),
    b: DuplicateSide(
      registrationId: 'r2',
      status: 'submitted',
      groupName: 'Patel family',
      contactName: 'Ramesh Patel',
      submittedAt: DateTime.utc(2027, 2, 3, 18),
      people: const [
        DuplicatePerson(id: 'b1', name: 'Ramesh Patel', categoryId: 'adult'),
        DuplicatePerson(id: 'b2', name: 'Dev Patel', categoryId: 'child'),
      ],
    ),
    matches: const [(a: 'a1', b: 'b1')],
  );

  Future<RolesRobot> open(
    WidgetTester tester, {
    String as = 'owner',
    required String location,
    Size size = const Size(375, 2600),
    bool dark = false,
    Locale? locale,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    harness = RolesHarness(signedInAs: as, initialLocation: location);
    addTearDown(() async => harness.database.close());
    await harness.seed(
      roles: const {
        'owner': ['owner'],
        'sam': ['participant'],
      },
    );
    await harness.firestore.doc(e).update({
      'settings.categories': [
        {'id': 'adult', 'name': 'Adult', 'minAge': 18},
        {'id': 'child', 'name': 'Child', 'maxAge': 17},
      ],
    });
    await harness.firestore.doc('$e/groups/g1').set({
      'name': 'Patels',
      'sortName': 'patels',
      'adultUids': <String>[],
      'registrationId': 'r1',
      'registrationStatus': 'submitted',
    });
    Future<void> person(String id, String name, {bool flagged = false}) =>
        harness.firestore.doc('$e/participants/$id').set({
          'name': name,
          'sortName': name.toLowerCase(),
          'groupId': 'g1',
          'isChild': false,
          'status': 'active',
          'createdBy': 'owner',
          'registrationId': 'r1',
          'registrationStatus': 'submitted',
          'possibleDuplicate': flagged,
        });
    await person('a1', 'Ramesh Patel', flagged: true);
    await person('x1', 'Gita Rao');
    harness.calls.duplicatePairs.add(pair());
    harness.calls.groupRegistrations['g1'] = const GroupRegistration(
      registrationId: 'r1',
      status: 'submitted',
      contactName: 'Ramesh Patel',
      duplicateOf: ['r2'],
    );
    await tester.pumpWidget(
      harness.buildApp(
        overrides: [qrRendererProvider.overrideWithValue(FakeQrRenderer())],
        themeMode: dark ? ThemeMode.dark : null,
        locale: locale,
      ),
    );
    final robot = RolesRobot(tester);
    await robot.settle();
    return robot;
  }

  testWidgets('Req 39, B-11: the committee filters People to possible '
      'duplicates, compares the pair side by side and merges it', (
    tester,
  ) async {
    final robot = await open(tester, location: '$base/people');
    await robot.tap(const Key('people.roster.possibleDuplicate'));
    expect(find.byKey(const Key('people.tile.a1')), findsOneWidget);
    expect(find.byKey(const Key('people.tile.x1')), findsNothing);

    await robot.tap(const Key('people.roster.reviewDuplicates'));
    await robot.finishTransition();
    expect(find.text('Patels and Patel family'), findsOneWidget);
    expect(find.text('1 person matches'), findsOneWidget);

    await robot.tap(const Key('$k.pair.$pairId'));
    await robot.finishTransition();
    // Both sides, with age bands and never a birth date or email.
    expect(find.byKey(const Key('$k.side.r1')), findsOneWidget);
    expect(find.byKey(const Key('$k.side.r2')), findsOneWidget);
    expect(find.text('Dev Patel · Child'), findsOneWidget);
    // The earlier registration is kept, with the matcher's people.
    expect(find.byKey(const Key('$k.kept.r1')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('$k.person.b1')),
        matching: find.text('Same as Ramesh Patel'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('$k.person.b2')),
        matching: find.text('Moves across as new'),
      ),
      findsOneWidget,
    );

    // Nothing merges without asking.
    await robot.tap(const Key('$k.mergeButton'));
    expect(find.text('Merge these registrations?'), findsOneWidget);
    expect(
      find.textContaining(
        'Patel family will be cancelled as merged into Patels',
      ),
      findsOneWidget,
    );
    await robot.tap(const Key('$k.confirm.cancel'));
    expect(harness.calls.duplicateActions, isEmpty);

    await robot.tap(const Key('$k.mergeButton'));
    await robot.tap(const Key('$k.confirm.go'));
    await robot.finishTransition();
    expect(harness.calls.duplicateActions, ['merge:r1<r2:a1=b1']);
    expect(find.text('Merged.'), findsOneWidget);
    // Back on the list, which the server has emptied.
    expect(find.byKey(const Key('$k.empty')), findsOneWidget);
    await robot.finish();
  });

  testWidgets('keeping the other side and marking people changes what '
      'merges', (tester) async {
    final robot = await open(
      tester,
      location: '$base/people/duplicates/$pairId',
    );
    await robot.tap(const Key('$k.keep.b'));
    expect(find.byKey(const Key('$k.kept.r2')), findsOneWidget);
    // Kamla is someone new by default; mark her as Dev to test the sheet,
    // then Ramesh as nobody.
    await robot.tap(const Key('$k.person.a2'));
    expect(find.text('Who is Kamla Patel?'), findsOneWidget);
    await robot.tap(const Key('$k.same.a2.b2'));
    await robot.tap(const Key('$k.person.a1'));
    await robot.tap(const Key('$k.same.a1.new'));
    await robot.tap(const Key('$k.mergeButton'));
    await robot.tap(const Key('$k.confirm.go'));
    expect(harness.calls.duplicateActions, ['merge:r2<r1:b2=a2']);
    await robot.finish();
  });

  testWidgets('Req 41: Not a duplicate asks first, then clears the pair', (
    tester,
  ) async {
    final robot = await open(tester, location: '$base/people/duplicates');
    await robot.tap(const Key('$k.pair.$pairId'));
    await robot.finishTransition();
    await robot.tap(const Key('$k.notDuplicate'));
    expect(
      find.text(
        "These two registrations won't be flagged as duplicates again.",
      ),
      findsOneWidget,
    );
    await robot.tap(const Key('$k.confirm.go'));
    await robot.finishTransition();
    expect(harness.calls.duplicateActions, ['clear:$pairId']);
    expect(find.byKey(const Key('$k.empty')), findsOneWidget);
    await robot.finish();
  });

  testWidgets('a registration that changed meanwhile is refused and the pair '
      'reloads', (tester) async {
    final robot = await open(
      tester,
      location: '$base/people/duplicates/$pairId',
    );
    harness.calls.mergeRefusal = 'wrongStatus';
    harness.calls.duplicatePairs.clear();
    await robot.tap(const Key('$k.mergeButton'));
    await robot.tap(const Key('$k.confirm.go'));
    expect(
      find.text('One of these registrations has changed. Check them again.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('$k.gone')), findsOneWidget);
    await robot.finish();
  });

  testWidgets('the group\'s registration and the Registration summary link '
      'to the pairs', (tester) async {
    var robot = await open(tester, location: '$base/people/registration/g1');
    await robot.tap(const Key('registration.group.compare.r2'));
    await robot.finishTransition();
    expect(find.byKey(const Key('$k.merge')), findsOneWidget);
    await robot.finish();
    robot = await open(tester, location: '$base/registration');
    await robot.tap(const Key('registration.summary.duplicates'));
    await robot.finishTransition();
    expect(find.byKey(const Key('$k.pair.$pairId')), findsOneWidget);
    await robot.finish();
  });

  testWidgets('needs registrations.manage, and People shows no chip without '
      'it', (tester) async {
    var robot = await open(
      tester,
      as: 'sam',
      location: '$base/people/duplicates',
    );
    expect(find.byKey(const Key('$k.body')), findsNothing);
    expect(harness.calls.calls, isNot(contains(startsWith('getDuplicates'))));
    await robot.finish();
    robot = await open(tester, as: 'sam', location: '$base/people');
    expect(
      find.byKey(const Key('people.roster.possibleDuplicate')),
      findsNothing,
    );
    await robot.finish();
  });

  testWidgets('from 600 px the two registrations sit side by side', (
    tester,
  ) async {
    final robot = await open(
      tester,
      location: '$base/people/duplicates/$pairId',
      size: const Size(1200, 1600),
    );
    final a = tester.getTopLeft(find.byKey(const Key('$k.side.r1')));
    final b = tester.getTopLeft(find.byKey(const Key('$k.side.r2')));
    expect(a.dy, b.dy);
    expect(b.dx, greaterThan(a.dx));
    await robot.finish();
  });

  for (final locale in [null, const Locale('gu')]) {
    testWidgets('Req 71: fits a 320 px phone at 200% text in dark mode '
        '(${locale?.languageCode ?? 'en'})', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final at in [
        '$base/people/duplicates',
        '$base/people/duplicates/$pairId',
      ]) {
        final robot = await open(
          tester,
          location: at,
          size: const Size(320, 5000),
          dark: true,
          locale: locale,
        );
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(Key(at.endsWith(pairId) ? '$k.merge' : '$k.body')),
          findsOneWidget,
        );
        await robot.finish();
      }
    });
  }
}
