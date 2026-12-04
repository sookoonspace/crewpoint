import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/features/registration/domain/public_event.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart';

/// Spec #233 Req 47-49 (#252): what a personal link shows, and the answers
/// a guest gives on it.
Map<String, Object?> viewMap({int extraGuests = 1}) => {
  'state': 'open',
  'title': 'Asha & Ravi',
  'timeZone': 'America/Chicago',
  'groupName': 'Shah',
  'extraGuests': extraGuests,
  'guests': [
    {
      'id': 'anil',
      'name': 'Anil',
      'answer': 'yes',
      'answers': {'meal': 'Veg'},
    },
    {
      'id': 'mira',
      'name': 'Mira',
      'answer': null,
      'answers': <String, Object?>{},
    },
    {'id': 'kid', 'name': 'Dev', 'isChild': true, 'categoryId': 'child'},
    {
      'id': 'x1',
      'name': 'Ravi',
      'guestOf': 'anil',
      'answer': 'yes',
      'answers': {'meal': 'Chicken'},
    },
  ],
  'fields': [
    {
      'id': 'meal',
      'label': 'Meal',
      'type': 'singleChoice',
      'options': ['Veg', 'Chicken'],
      'required': true,
    },
    {'id': 'kidsMenu', 'label': 'Kids menu', 'type': 'yesNo'},
    {
      'id': 'side',
      'label': 'Side',
      'type': 'singleChoice',
      'options': ['Bride', 'Groom'],
      'scope': 'group',
    },
  ],
  'conditions': {
    'kidsMenu': {'categoryId': 'child'},
  },
  'groupAnswers': {'side': 'Bride'},
  'answered': true,
};

void main() {
  test('reads the party: invited guests, their extras and the questions', () {
    final view = RsvpView.fromMap(viewMap());
    expect(view.state, PublicEventState.open);
    expect(view.event.title, 'Asha & Ravi');
    expect(view.invited.map((g) => g.name), ['Anil', 'Mira', 'Dev']);
    expect(view.invited.first.answer, RsvpAnswer.yes);
    expect(view.invited[1].answer, isNull);
    expect(view.extrasOf('anil').single.name, 'Ravi');
    expect(view.personFields.map((f) => f.id), ['meal', 'kidsMenu']);
    expect(view.groupFields.single.id, 'side');
  });

  test('a draft starts from the saved answers', () {
    final draft = RsvpDraft.from(RsvpView.fromMap(viewMap()));
    expect(draft.answers, {'anil': RsvpAnswer.yes});
    expect(draft.extras.single.id, 'x1');
    expect(draft.groupAnswers, {'side': 'Bride'});
  });

  test('questions follow conditions: the kids menu only for a child', () {
    final view = RsvpView.fromMap(viewMap());
    final draft = RsvpDraft.from(view);
    expect(draft.questionsFor(view, 'anil').map((f) => f.id), ['meal']);
    expect(draft.questionsFor(view, 'kid').map((f) => f.id), [
      'meal',
      'kidsMenu',
    ]);
  });

  test('a host no longer saying Yes takes their extra guests with them', () {
    final view = RsvpView.fromMap(viewMap());
    final draft = RsvpDraft.from(view).answer('anil', RsvpAnswer.maybe);
    expect(draft.extras, isEmpty);
  });

  test(
    'Yes needs required answers; Maybe does not; extras stay within the allowance',
    () {
      final view = RsvpView.fromMap(viewMap());
      var draft = RsvpDraft.from(
        view,
      ).answer('mira', RsvpAnswer.yes).answer('kid', RsvpAnswer.maybe);
      expect(draft.problems(view), ['people.mira.meal']);
      draft = draft
          .setAnswer('mira', 'meal', 'Veg')
          .addExtra('mira')
          .setExtraAnswer(1, 'meal', 'Veg');
      expect(draft.problems(view), ['extras']);
    },
  );

  test('saves answers, the questions shown, and names an unnamed guest', () {
    final view = RsvpView.fromMap(viewMap(extraGuests: 2));
    final draft = RsvpDraft.from(view)
        .answer('mira', RsvpAnswer.no)
        .setAnswer('anil', 'kidsMenu', true)
        .addExtra('anil')
        .setExtraAnswer(1, 'meal', 'Veg');
    final map = draft.toSaveMap(
      token: 't',
      view: view,
      unnamed: (host) => 'Guest of $host',
    );
    expect(map['token'], 't');
    expect(map['answers'], {'anil': 'yes', 'mira': 'no'});
    // A hidden question is left out.
    expect(map['people'], {
      'anil': {'meal': 'Veg'},
    });
    expect(map['extras'], [
      {
        'id': 'x1',
        'name': 'Ravi',
        'guestOf': 'anil',
        'answers': {'meal': 'Chicken'},
      },
      {
        'name': 'Guest of Anil',
        'guestOf': 'anil',
        'answers': {'meal': 'Veg'},
      },
    ]);
    expect(map['groupAnswers'], {'side': 'Bride'});
  });
}
