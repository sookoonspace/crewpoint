import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crewpoint_app/app/features/participants/domain/models/category_preview.dart';

import '../harness/roles_harness.dart';
import '../robots/roles_robot.dart';

/// #76 (Req 41, 42; GE-04, GAP-WED-14, Z-01): custom fields and categories.
/// An organizer asks for a diet and a private allergy, adds Child and Adult,
/// and the roster filters by both. Categories come from the private birth
/// date, so the roster shows an age band, never the date.
void main() {
  late RolesHarness harness;
  const e = 'events/${RolesHarness.eventId}';
  const base = '/dashboard/event/${RolesHarness.eventId}';

  Future<void> person(
    String id,
    String name, {
    String? groupId,
    String? categoryId,
    Map<String, Object?> fields = const {},
  }) => harness.firestore.doc('$e/participants/$id').set({
    'name': name,
    'sortName': name.toLowerCase(),
    'groupId': groupId,
    'isChild': categoryId == 'child',
    'status': 'active',
    'createdBy': 'owner',
    'categoryId': ?categoryId,
    'fields': fields,
    'filterTags': [
      for (final entry in fields.entries) '${entry.key}=${entry.value}',
    ],
  });

  Future<RolesRobot> open(
    WidgetTester tester, {
    String as = 'owner',
    required String location,
    bool seedFields = true,
    String anaBirthDate = '2008-07-04',
    bool categories = true,
    List<String> languages = const ['en'],
  }) async {
    tester.view.physicalSize = const Size(375, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    harness = RolesHarness(signedInAs: as, initialLocation: location);
    addTearDown(() async => harness.database.close());
    await harness.seed(
      roles: {
        'owner': const ['owner'],
        'lead': const ['crewLead'],
        'parent': const ['participant'],
        'plain': const ['participant'],
      },
      groupIds: {
        'parent': const ['f1'],
      },
    );
    final db = harness.firestore;
    // The convention starts on 3 July 2026.
    await db.doc(e).update({
      'startDate': Timestamp.fromDate(DateTime.utc(2026, 7, 3)),
      'dateOnly': true,
      'languages': languages,
      'settings': {
        if (categories)
          'categories': [
            {'id': 'child', 'name': 'Child', 'maxAge': 17, 'isChild': true},
            {'id': 'adult', 'name': 'Adult', 'minAge': 18},
          ],
      },
    });
    await db.doc('$e/groups/f1').set({
      'name': 'Shahs',
      'sortName': 'shahs',
      'adultUids': ['parent'],
    });
    if (seedFields) {
      await db.doc('$e/fields/diet').set({
        'label': 'Diet',
        'type': 'singleChoice',
        'options': ['Jain', 'Veg'],
        'required': true,
        'scope': 'participant',
        'visibility': 'standard',
        'order': 0,
      });
      await db.doc('$e/fields/allergy').set({
        'label': 'Allergy',
        'type': 'text',
        'options': <String>[],
        'required': false,
        'scope': 'participant',
        'visibility': 'private',
        'order': 1,
      });
      await db.doc('$e/fields/hotel').set({
        'label': 'Hotel',
        'type': 'text',
        'options': <String>[],
        'required': false,
        'scope': 'group',
        'visibility': 'standard',
        'order': 2,
      });
    }
    await person(
      'ana',
      'Ana Shah',
      groupId: 'f1',
      categoryId: 'child',
      fields: {'diet': 'Jain'},
    );
    await db.doc('$e/participants/ana/private/details').set({
      'birthDate': anaBirthDate,
      'fields': {'allergy': 'Peanuts'},
    });
    await person(
      'raj',
      'Raj Patel',
      categoryId: 'adult',
      fields: {'diet': 'Veg'},
    );
    await person(
      'gil',
      'Gil Guest',
      categoryId: 'adult',
      fields: {'diet': 'Jain'},
    );
    await tester.pumpWidget(harness.buildApp());
    final robot = RolesRobot(tester);
    await robot.settle();
    return robot;
  }

  Future<Map<String, dynamic>?> doc(String path) async =>
      (await harness.firestore.doc(path).get()).data();

  testWidgets('GE-04 an organizer adds a field, with choices, from the Fields '
      'screen', (tester) async {
    final robot = await open(
      tester,
      location: '$base/fields',
      seedFields: false,
    );
    expect(find.byKey(const Key('fields.empty')), findsOneWidget);
    await robot.tap(const Key('fields.add'));
    await tester.enterText(
      find.byKey(const Key('fields.editor.label')),
      'Meal',
    );
    await robot.tap(const Key('fields.editor.type'));
    await tester.tap(find.text('One choice').last);
    await robot.settle();
    await tester.enterText(
      find.byKey(const Key('fields.editor.options')),
      'Fish\nVeg\n\nVeg',
    );
    await robot.tap(const Key('fields.editor.required'));
    await robot.tap(const Key('fields.editor.save'));
    final saved = await harness.firestore.collection('$e/fields').get();
    final meal = saved.docs.single.data();
    expect(meal['label'], 'Meal');
    expect(meal['type'], 'singleChoice');
    expect(meal['options'], ['Fish', 'Veg']);
    expect(meal['required'], isTrue);
    expect(meal['visibility'], 'standard');
    expect(find.text('Meal'), findsOneWidget);
    await robot.finish();
  });

  testWidgets('Spec #233 Req 58: with Gujarati offered, the question and its '
      'choices are typed in Gujarati too', (tester) async {
    final robot = await open(
      tester,
      location: '$base/fields',
      seedFields: false,
      languages: const ['gu', 'en'],
    );
    await robot.tap(const Key('fields.add'));
    await tester.enterText(
      find.byKey(const Key('fields.editor.label')),
      'Meal',
    );
    await tester.enterText(
      find.byKey(const Key('fields.editor.label.gu')),
      'ભોજન',
    );
    await robot.tap(const Key('fields.editor.type'));
    await tester.tap(find.text('One choice').last);
    await robot.settle();
    await tester.enterText(
      find.byKey(const Key('fields.editor.options')),
      'Fish\nVeg',
    );
    // A blank line keeps the English for that choice.
    await tester.enterText(
      find.byKey(const Key('fields.editor.options.gu')),
      '\nશાકાહારી\n',
    );
    await robot.tap(const Key('fields.editor.save'));
    final meal = (await harness.firestore.collection('$e/fields').get())
        .docs
        .single
        .data();
    expect(meal['options'], ['Fish', 'Veg']);
    expect(meal['gu'], {
      'label': 'ભોજન',
      'options': ['', 'શાકાહારી'],
    });
    await robot.finish();
  });

  testWidgets('without Gujarati offered there are no Gujarati boxes', (
    tester,
  ) async {
    final robot = await open(
      tester,
      location: '$base/fields',
      seedFields: false,
    );
    await robot.tap(const Key('fields.add'));
    expect(find.byKey(const Key('fields.editor.label.gu')), findsNothing);
    await robot.finish();
  });

  testWidgets('more Gujarati choices than English ones are refused', (
    tester,
  ) async {
    final again = await open(
      tester,
      location: '$base/fields',
      seedFields: false,
      languages: const ['en', 'gu'],
    );
    await again.tap(const Key('fields.add'));
    await tester.enterText(
      find.byKey(const Key('fields.editor.label')),
      'Meal',
    );
    await again.tap(const Key('fields.editor.type'));
    await tester.tap(find.text('One choice').last);
    await again.settle();
    await tester.enterText(
      find.byKey(const Key('fields.editor.options')),
      'Veg',
    );
    await tester.enterText(
      find.byKey(const Key('fields.editor.options.gu')),
      'શાકાહારી\nમાછલી',
    );
    await again.tap(const Key('fields.editor.save'));
    expect(
      find.text('There are more Gujarati choices than English ones.'),
      findsOneWidget,
    );
    expect(
      (await harness.firestore.collection('$e/fields').get()).docs,
      isEmpty,
    );
    await again.finish();
  });

  testWidgets('an organizer adds Child and Adult in one step', (tester) async {
    final robot = await open(
      tester,
      location: '$base/fields',
      categories: false,
    );
    await robot.tap(const Key('fields.category.preset'));
    final settings = (await doc(e))!['settings'] as Map;
    expect((settings['categories'] as List).map((c) => (c as Map)['id']), [
      'child',
      'adult',
    ]);
    await robot.finish();
  });

  testWidgets('only event.manage opens the Fields screen', (tester) async {
    final robot = await open(tester, as: 'lead', location: '$base/fields');
    expect(find.byKey(const Key('roles.noAccess')), findsOneWidget);
    await robot.finish();
  });

  testWidgets('Z-01 the convention boundary: 17 on the first day is a child', (
    tester,
  ) async {
    final robot = await open(tester, location: '$base/people/ana');
    expect(find.text('Child, from the birth date'), findsOneWidget);
    await robot.finish();
  });

  testWidgets('Z-01 the convention boundary: 18 on the first day is an adult, '
      'and saving stores the band', (tester) async {
    final robot = await open(
      tester,
      location: '$base/people/ana',
      anaBirthDate: '2008-07-03',
    );
    expect(find.text('Adult, from the birth date'), findsOneWidget);
    await robot.tap(const Key('people.edit.save'));
    final ana = (await doc('$e/participants/ana'))!;
    expect(ana['categoryId'], 'adult');
    expect(ana['isChild'], isFalse);
    await robot.finish();
  });

  testWidgets('GAP-WED-14 answers are saved, standard on the person with a '
      'filter tag, private apart', (tester) async {
    final robot = await open(tester, location: '$base/people/raj');
    // Choices are chips now (Spec #186 Req 29), one key per answer.
    await robot.tap(const Key('people.answer.diet.Jain'));
    await tester.enterText(
      find.byKey(const Key('people.answer.allergy')),
      'Shellfish',
    );
    await robot.tap(const Key('people.edit.save'));
    final raj = (await doc('$e/participants/raj'))!;
    expect(raj['fields'], {'diet': 'Jain'});
    expect(raj['filterTags'], ['diet=Jain']);
    expect(raj.toString(), isNot(contains('Shellfish')));
    expect(
      ((await doc('$e/participants/raj/private/details'))!['fields']
          as Map)['allergy'],
      'Shellfish',
    );
    await robot.finish();
  });

  testWidgets('a required answer is asked for, and the form is kept', (
    tester,
  ) async {
    final robot = await open(tester, location: '$base/people/new');
    await tester.enterText(
      find.byKey(const Key('people.edit.name')),
      'No Diet',
    );
    await robot.tap(const Key('people.edit.save'));
    expect(find.text('Choose an answer.'), findsOneWidget);
    expect(find.text('No Diet'), findsOneWidget);
    final added = await harness.firestore
        .collection('$e/participants')
        .where('name', isEqualTo: 'No Diet')
        .get();
    expect(added.docs, isEmpty);
    await robot.finish();
  });

  testWidgets('Z-01 the roster shows age bands and filters by category and by '
      'an answer', (tester) async {
    final robot = await open(tester, location: '$base/people');
    expect(
      find.descendant(
        of: find.byKey(const Key('people.tile.ana')),
        matching: find.textContaining('Child'),
      ),
      findsWidgets,
    );
    expect(find.textContaining('2008'), findsNothing);
    await robot.tap(const Key('people.roster.categoryFilter'));
    await tester.tap(find.byKey(const Key('people.roster.category.adult')));
    await robot.settle();
    expect(find.byKey(const Key('people.tile.ana')), findsNothing);
    expect(find.byKey(const Key('people.tile.raj')), findsOneWidget);
    await robot.tap(const Key('people.roster.fieldFilter'));
    await robot.tap(const Key('people.roster.answer.diet=Jain'));
    expect(find.byKey(const Key('people.tile.gil')), findsOneWidget);
    expect(find.byKey(const Key('people.tile.raj')), findsNothing);
    // Private fields never offer a filter.
    await robot.finish();
  });

  testWidgets('Z-01 a crew lead sees standard answers but not private ones', (
    tester,
  ) async {
    final robot = await open(tester, as: 'lead', location: '$base/people/ana');
    expect(find.byKey(const Key('people.answer.diet')), findsOneWidget);
    expect(find.byKey(const Key('people.answer.allergy')), findsNothing);
    expect(find.text('Peanuts'), findsNothing);
    await robot.finish();
  });

  testWidgets('a linked adult answers their group’s questions', (tester) async {
    final robot = await open(tester, as: 'parent', location: '$base/people');
    // Through "Your {group}" and "Edit answers" (Spec #186 Req 26).
    await robot.tap(const Key('people.roster.ownGroup.f1.editAnswers'));
    await robot.finishTransition();
    // Answers only: the name is shown, not edited.
    expect(find.byKey(const Key('people.groupEntry.groupName')), findsNothing);
    await robot.reveal(
      find.byKey(const Key('people.groupEntry.group.answer.hotel')),
    );
    await tester.enterText(
      find.byKey(const Key('people.groupEntry.group.answer.hotel')),
      'Inn',
    );
    await robot.tap(const Key('people.groupEntry.save'));
    await robot.finishTransition();
    expect(((await doc('$e/groups/f1'))!['fields'] as Map)['hotel'], 'Inn');
    await robot.finish();
  });

  testWidgets(
    'the Fields screen fits a 375 px phone at 200% text, in dark mode',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final robot = await open(tester, location: '$base/fields');
      expect(tester.takeException(), isNull);
      await robot.tap(const Key('fields.tile.diet'));
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byKey(const Key('fields.editor.required'))).height,
        greaterThan(47),
      );
      await robot.finish();
    },
  );

  group('changing an age group with people already registered (#351)', () {
    const m = 'fields.ageMoves';

    /// Opens Child, sets its oldest age to 12 and saves.
    Future<RolesRobot> changeChildAge(
      WidgetTester tester, {
      CategoryPreview? preview,
      Size? size,
    }) async {
      final robot = await open(tester, location: '$base/fields');
      if (size != null) {
        tester.view.physicalSize = size;
        await robot.settle();
      }
      if (preview != null) {
        harness.calls.categoryPreviews[RolesHarness.eventId] = preview;
      }
      await robot.tap(const Key('fields.category.child'));
      await robot.finishTransition();
      await robot.typeInto(const Key('fields.category.maxAge'), '12');
      await robot.tap(const Key('fields.category.save'));
      await robot.finishTransition();
      return robot;
    }

    const moving = CategoryPreview(
      total: 3,
      moves: [(from: 'child', to: 'adult', count: 3)],
      noBirthDate: 1,
      priced: true,
      canUpdateFees: true,
    );

    testWidgets('nobody moves: it saves at once', (tester) async {
      final robot = await changeChildAge(tester);
      expect(find.byKey(const Key('$m.sheet')), findsNothing);
      final saved = harness.calls.categorySaves.single;
      expect(saved['existing'], 'keep');
      final settings = (await doc(e))!['settings'] as Map;
      expect(((settings['categories'] as List).first as Map)['maxAge'], 12);
      await robot.finish();
    });

    testWidgets('C-08 people would move: the organizer moves them and lets '
        'their fees follow', (tester) async {
      final robot = await changeChildAge(tester, preview: moving);
      expect(
        find.text(
          '3 people already registered would move to a different category:',
        ),
        findsOneWidget,
      );
      expect(find.text('3 from Child to Adult'), findsOneWidget);
      expect(
        find.text('1 person without a birth date stays where they are.'),
        findsOneWidget,
      );
      // Fees are asked only once moving.
      expect(find.byKey(const Key('$m.feesUpdate')), findsNothing);
      await robot.tap(const Key('$m.move'));
      await robot.tap(const Key('$m.feesUpdate'));
      await robot.tap(const Key('$m.save'));
      await robot.finishTransition();
      final saved = harness.calls.categorySaves.single;
      expect((saved['existing'], saved['fees']), ('move', 'update'));
      expect(find.text('Saved. 3 people moved.'), findsOneWidget);
      robot.expectHidden(const Key('fields.categoryEditor'));
      await robot.finish();
    });

    testWidgets('the safe choice is the default: keep them where they are', (
      tester,
    ) async {
      final robot = await changeChildAge(tester, preview: moving);
      await robot.tap(const Key('$m.save'));
      await robot.finishTransition();
      final saved = harness.calls.categorySaves.single;
      expect((saved['existing'], saved['fees']), ('keep', 'keep'));
      await robot.finish();
    });

    testWidgets('without money.refund, fees stay as they are', (tester) async {
      final robot = await changeChildAge(
        tester,
        preview: const CategoryPreview(
          total: 3,
          moves: [(from: 'child', to: 'adult', count: 3)],
          priced: true,
        ),
      );
      await robot.tap(const Key('$m.move'));
      expect(find.byKey(const Key('$m.feesOnlyFinance')), findsOneWidget);
      await robot.tap(const Key('$m.save'));
      await robot.finishTransition();
      final saved = harness.calls.categorySaves.single;
      expect((saved['existing'], saved['fees']), ('move', 'keep'));
      await robot.finish();
    });

    testWidgets('Cancel saves nothing and keeps the editor open', (
      tester,
    ) async {
      final robot = await changeChildAge(tester, preview: moving);
      await robot.tap(const Key('$m.cancel'));
      await robot.finishTransition();
      expect(harness.calls.categorySaves, isEmpty);
      await robot.expectFound(const Key('fields.categoryEditor'));
      await robot.finish();
    });

    testWidgets('a failed save says so in the editor', (tester) async {
      final robot = await open(tester, location: '$base/fields');
      harness.calls.categoryRefusal = 'feesNeedRefund';
      await robot.tap(const Key('fields.category.child'));
      await robot.finishTransition();
      await robot.typeInto(const Key('fields.category.maxAge'), '12');
      await robot.tap(const Key('fields.category.save'));
      await robot.finishTransition();
      await robot.expectFound(const Key('fields.category.error'));
      await robot.finish();
    });

    testWidgets('works at 320 px with 200% text in dark mode', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final robot = await changeChildAge(
        tester,
        preview: moving,
        size: const Size(320, 4000),
      );
      await robot.tap(const Key('$m.move'));
      await robot.expectFound(const Key('$m.feesUpdate'));
      expect(tester.takeException(), isNull);
      await robot.finish();
    });
  });
}
