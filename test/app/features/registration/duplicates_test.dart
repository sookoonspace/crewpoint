import 'package:flutter_test/flutter_test.dart';

import 'package:crewpoint_app/app/features/registration/domain/duplicates.dart';

void main() {
  DuplicatePair pair() => DuplicatePair.tryParse({
    'pairId': 'r1__r2',
    'a': {
      'registrationId': 'r1',
      'status': 'submitted',
      'groupName': 'Patel',
      'submittedAt': 1000,
      'people': [
        {'id': 'a1', 'name': 'Ramesh Patel', 'categoryId': 'adult'},
        {'id': 'a2', 'name': 'Kamla Patel', 'categoryId': 'adult'},
      ],
    },
    'b': {
      'registrationId': 'r2',
      'status': 'submitted',
      'groupName': 'Patels',
      'submittedAt': 2000,
      'people': [
        {'id': 'b1', 'name': 'Ramesh Patel'},
        {'id': 'b2', 'name': 'Dev Patel'},
      ],
    },
    'matches': [
      {'a': 'a1', 'b': 'b1'},
    ],
  })!;

  test('the pair ID is the two registrations, sorted', () {
    expect(duplicatePairId('r2', 'r1'), 'r1__r2');
  });

  test('parses both sides and the matches', () {
    final p = pair();
    expect(p.a.people.map((x) => x.name), ['Ramesh Patel', 'Kamla Patel']);
    expect(p.b.people.first.categoryId, isNull);
    expect(p.matches, [(a: 'a1', b: 'b1')]);
    expect(DuplicatePair.tryParse({'pairId': 'x'}), isNull);
  });

  test('starts keeping the earlier registration with the matched people', () {
    final c = MergeChoice.start(pair());
    expect(c.keep.registrationId, 'r1');
    expect(c.same, [(keep: 'a1', merge: 'b1')]);
    expect(c.moving.map((p) => p.id), ['b2']);
  });

  test('keeping the other side turns the matches round', () {
    final c = MergeChoice.start(pair()).keeping(a: false);
    expect(c.keep.registrationId, 'r2');
    expect(c.same, [(keep: 'b1', merge: 'a1')]);
    expect(c.moving.map((p) => p.id), ['a2']);
  });

  test('marks people, and a kept person is matched once', () {
    var c = MergeChoice.start(pair()).mark('b2', 'a2');
    expect(c.same, [(keep: 'a1', merge: 'b1'), (keep: 'a2', merge: 'b2')]);
    // b1 now taking a2 frees b2.
    c = c.mark('b1', 'a2');
    expect(c.same, [(keep: 'a2', merge: 'b1')]);
    expect(c.moving.map((p) => p.id), ['b2']);
    c = c.mark('b1', null);
    expect(c.same, isEmpty);
  });
}
