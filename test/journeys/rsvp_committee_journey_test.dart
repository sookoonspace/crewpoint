import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/features/registration/presentation/widgets/registration_status.dart';

import '../harness/roles_harness.dart';
import '../robots/roles_robot.dart';

/// #252 (Spec #233 Req 13, 65): the committee makes a group's personal link
/// from its sheet, and People lists who on a link has not answered.
void main() {
  late RolesHarness harness;
  const e = 'events/${RolesHarness.eventId}';
  const base = '/dashboard/event/${RolesHarness.eventId}';

  Future<RolesRobot> open(WidgetTester tester, {String as = 'owner'}) async {
    tester.view.physicalSize = const Size(375, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    harness = RolesHarness(signedInAs: as, initialLocation: '$base/people');
    addTearDown(() async => harness.database.close());
    await harness.seed(
      roles: const {
        'owner': ['owner'],
        'sam': ['participant'],
      },
    );
    await harness.firestore.doc('$e/groups/g1').set({
      'name': 'Shahs',
      'sortName': 'shahs',
      'adultUids': <String>[],
    });
    Future<void> person(
      String id,
      String name,
      String? rsvp, {
      String? guestOf,
    }) => harness.firestore.doc('$e/participants/$id').set({
      'name': name,
      'sortName': name.toLowerCase(),
      'groupId': 'g1',
      'isChild': false,
      'status': 'active',
      'createdBy': 'owner',
      'rsvp': ?rsvp,
      'guestOf': ?guestOf,
      if (rsvp != null && rsvp != 'notAnswered')
        'registrationStatus': 'submitted',
    });
    await person('p1', 'Anil Shah', 'yes');
    await person('p2', 'Mira Shah', 'notAnswered');
    await person('p3', 'Gil Guest', null);
    await person('p4', 'Dev Shah', 'no');
    await person('p5', 'Tara Shah', 'maybe');
    await person('p6', 'Ravi Patel', 'yes', guestOf: 'p1');
    await tester.pumpWidget(harness.buildApp());
    final robot = RolesRobot(tester);
    await robot.settle();
    return robot;
  }

  testWidgets('Req 65: Not answered lists only people on a link who have '
      'not answered', (tester) async {
    final robot = await open(tester);
    await robot.tap(const Key('people.roster.notAnswered'));
    expect(find.byKey(const Key('people.tile.p2')), findsOneWidget);
    expect(find.byKey(const Key('people.tile.p1')), findsNothing);
    expect(find.byKey(const Key('people.tile.p3')), findsNothing);
    await robot.tap(const Key('people.roster.notAnswered'));
    expect(find.byKey(const Key('people.tile.p3')), findsOneWidget);
    await robot.finish();
  });

  testWidgets('People shows each answer on a link, never "Submitted" for '
      'No or Maybe', (tester) async {
    final robot = await open(tester);
    expect(find.text('Shahs · Coming'), findsOneWidget);
    expect(find.text('Shahs · Not coming'), findsOneWidget);
    expect(find.text('Shahs · Maybe coming'), findsOneWidget);
    expect(find.text('Shahs · Not answered'), findsOneWidget);
    expect(find.text('Shahs · Guest of Anil Shah · Coming'), findsOneWidget);
    expect(find.textContaining('Submitted'), findsNothing);
    // The answer shows with an icon and colour too (Req 71).
    final icons = tester
        .widgetList<RsvpAnswerIcon>(find.byType(RsvpAnswerIcon))
        .map((i) => i.answer);
    expect(icons, containsAll(['yes', 'no', 'maybe', 'notAnswered']));
    await robot.finish();
  });

  testWidgets('Req 13: a group\'s sheet makes its personal link', (
    tester,
  ) async {
    final robot = await open(tester);
    await robot.tap(const Key('people.roster.groupFilter'));
    await tester.enterText(
      find.byKey(const Key('people.groupPicker.search')),
      'sha',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await robot.settle();
    await robot.tap(const Key('people.groupPicker.g1'));
    await robot.tap(const Key('people.roster.groupManage'));
    await robot.tap(const Key('people.group.rsvpLink'));
    await robot.tap(const Key('rsvp.link.create'));
    expect(harness.calls.rsvpLinkActions, ['create:g1']);
    expect(find.byKey(const Key('rsvp.link.url')), findsOneWidget);
    await robot.finish();
  });

  testWidgets('needs registrations.manage', (tester) async {
    final robot = await open(tester, as: 'sam');
    expect(find.byKey(const Key('people.roster.notAnswered')), findsNothing);
    await robot.finish();
  });
}
