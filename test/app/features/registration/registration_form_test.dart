import 'package:flutter_test/flutter_test.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_form.dart';

/// Spec #233 Req 2, 17, 18, 20, 21 (#242): the registration form's steps
/// and the checks made on Submit, before anything is sent. The server
/// checks the same again (`submitRegistration`).
void main() {
  Map<String, Object?> formMap({
    Map<String, Object?> blocks = const {},
    List<Object?>? choices,
  }) => {
    'slug': 'convention-2027',
    'title': 'Convention 2027',
    'timeZone': 'America/Chicago',
    'startDate': DateTime.utc(2027, 7, 16).millisecondsSinceEpoch,
    'endDate': DateTime.utc(2027, 7, 18).millisecondsSinceEpoch,
    'dateOnly': true,
    'deadline': null,
    'review': false,
    'blocks': {
      'people': true,
      'ageOnly': false,
      'stay': true,
      'sessionChoices': true,
      'waivers': false,
      'contact': true,
      ...blocks,
    },
    'sections': [
      {
        'id': 'food',
        'name': {'en': 'Food'},
        'fieldIds': ['diet', 'kids', 'hotel'],
      },
    ],
    'conditions': {
      'kids': {'categoryId': 'child'},
    },
    'categories': [
      {'id': 'child', 'name': 'Child', 'maxAge': 17, 'isChild': true},
      {'id': 'adult', 'name': 'Adult', 'minAge': 18},
    ],
    'fields': [
      {
        'id': 'diet',
        'label': 'Diet',
        'type': 'singleChoice',
        'options': ['Veg', 'Jain'],
        'required': true,
        'scope': 'participant',
        'visibility': 'standard',
      },
      {
        'id': 'kids',
        'label': 'Kids activities',
        'type': 'yesNo',
        'options': <String>[],
        'required': true,
        'scope': 'participant',
        'visibility': 'standard',
      },
      {
        'id': 'hotel',
        'label': 'Hotel',
        'type': 'text',
        'options': <String>[],
        'required': true,
        'scope': 'group',
        'visibility': 'standard',
      },
    ],
    'choices':
        choices ??
        [
          [
            {
              'id': 'park',
              'title': 'Park meal',
              'startAt': DateTime.utc(2027, 7, 17, 17).millisecondsSinceEpoch,
              'endAt': null,
            },
            {
              'id': 'lunch',
              'title': 'Hotel lunch',
              'startAt': DateTime.utc(
                2027,
                7,
                17,
                17,
                30,
              ).millisecondsSinceEpoch,
              'endAt': null,
            },
          ],
        ],
    'labels': <String, Object?>{},
    'registration': null,
  };

  final spec = RegistrationFormSpec.fromMap(formMap());

  test('reads the form the server sends', () {
    expect(spec.title, 'Convention 2027');
    expect(spec.startDate, DateTime.utc(2027, 7, 16));
    expect(spec.fields.map((f) => f.id), ['diet', 'kids', 'hotel']);
    expect(spec.choices.single.map((s) => s.id), ['park', 'lunch']);
    expect(spec.registration, isNull);
  });

  test(
    'steps follow the switched-on blocks, sections in order, then review',
    () {
      expect(spec.steps.map((s) => s.id), [
        'people',
        'section:food',
        'stay',
        'sessions',
        'contact',
        'review',
      ]);
      final bare = RegistrationFormSpec.fromMap(
        formMap(
          blocks: {'stay': false, 'sessionChoices': false, 'contact': false},
          choices: const [],
        ),
      );
      expect(bare.steps.map((s) => s.id), ['people', 'section:food', 'review']);
    },
  );

  test("a person's category comes from their birth date on the first day", () {
    expect(
      spec.categoryOf(const PersonEntry(birthDate: '2016-05-09'))?.id,
      'child',
    );
    expect(
      spec.categoryOf(const PersonEntry(birthDate: '1980-03-01'))?.id,
      'adult',
    );
    expect(spec.categoryOf(const PersonEntry()), isNull);
    final ages = RegistrationFormSpec.fromMap(
      formMap(blocks: {'ageOnly': true}),
    );
    expect(ages.categoryOf(const PersonEntry(age: 9))?.id, 'child');
  });

  group('problems on Submit', () {
    const asha = PersonEntry(
      name: 'Asha Patel',
      birthDate: '1980-03-01',
      answers: {'diet': 'Jain'},
    );
    const dev = PersonEntry(
      name: 'Dev Patel',
      birthDate: '2016-05-09',
      answers: {'diet': 'Veg', 'kids': true},
    );
    RegistrationDraft draft({
      List<PersonEntry> people = const [asha, dev],
      Map<String, Object?> groupAnswers = const {'hotel': 'Hilton'},
      String email = 'asha@example.com',
    }) => RegistrationDraft(
      submissionId: 's1',
      people: people,
      groupAnswers: groupAnswers,
      email: email,
    );

    test('a complete form has none', () {
      expect(spec.problems(draft()), isEmpty);
    });

    test('names, birth dates and required questions shown to someone', () {
      final found = spec.problems(
        draft(
          people: [
            const PersonEntry(name: ' ', answers: {'diet': 'Veg'}),
            dev.copyWith(answers: {'diet': 'Veg'}),
          ],
          groupAnswers: const {},
        ),
      );
      expect(found, [
        const FormProblem('people', 'name', person: 0),
        const FormProblem('people', 'birthDate', person: 0),
        const FormProblem('section:food', 'kids', person: 1),
        const FormProblem('section:food', 'hotel'),
      ]);
    });

    test('a hidden question is never required', () {
      // Kids activities is shown to children only; Asha is an adult.
      expect(spec.problems(draft(people: const [asha])), isEmpty);
    });

    test('at least one person, and an email for the confirmation', () {
      expect(spec.problems(draft(people: const [])), [
        const FormProblem('people', 'noPeople'),
      ]);
      expect(spec.problems(draft(email: 'nope')), [
        const FormProblem('contact', 'email'),
      ]);
    });

    test('one side of an either/or only, and leaving before arriving', () {
      final found = spec.problems(
        draft(
          people: [
            asha.copyWith(
              signUps: {'park', 'lunch'},
              arrivalAt: DateTime.utc(2027, 7, 17),
              departureAt: DateTime.utc(2027, 7, 16),
            ),
          ],
        ),
      );
      expect(found, [
        const FormProblem('stay', 'departureAt', person: 0),
        const FormProblem('sessions', 'signUps', person: 0),
      ]);
    });
  });

  test('what is sent drops answers a condition hides', () {
    const asha = PersonEntry(
      name: 'Asha Patel',
      birthDate: '1980-03-01',
      answers: {'diet': 'Jain', 'kids': true},
      signUps: {'park'},
    );
    final sent = spec.toSubmitMap(
      const RegistrationDraft(
        submissionId: 's1',
        people: [asha],
        groupAnswers: {'hotel': 'Hilton'},
        email: 'asha@example.com',
        phone: '312 555 0100',
      ),
    );
    expect(sent, {
      'slug': 'convention-2027',
      'submissionId': 's1',
      'groupName': '',
      'groupAnswers': {'hotel': 'Hilton'},
      'contact': {'email': 'asha@example.com', 'phone': '312 555 0100'},
      'consent': {'email': false, 'sms': false},
      'people': [
        {
          'name': 'Asha Patel',
          'birthDate': '1980-03-01',
          'answers': {'diet': 'Jain'},
          'signUps': ['park'],
        },
      ],
    });
  });

  test('#243: a draft survives a trip to storage and back, submission ID '
      'included', () {
    final draft = RegistrationDraft(
      submissionId: 's1',
      groupName: 'Patel family',
      email: 'asha@example.com',
      phone: '312 555 0100',
      groupAnswers: const {'hotel': 'Hilton'},
      people: [
        PersonEntry(
          name: 'Asha Patel',
          birthDate: '1980-03-01',
          answers: const {
            'diet': 'Jain',
            'kids': true,
            'days': ['Fri', 'Sat'],
          },
          arrivalAt: DateTime.utc(2027, 7, 16, 5),
          departureAt: DateTime.utc(2027, 7, 19, 4, 59),
          signUps: const {'park'},
        ),
        const PersonEntry(name: 'Dev', age: 9),
      ],
    );
    final back = RegistrationDraft.fromMap(draft.toMap());
    expect(back.submissionId, 's1');
    expect(back.groupName, 'Patel family');
    expect(back.email, 'asha@example.com');
    expect(back.phone, '312 555 0100');
    expect(back.groupAnswers, {'hotel': 'Hilton'});
    expect(back.people.first.name, 'Asha Patel');
    expect(back.people.first.birthDate, '1980-03-01');
    expect(back.people.first.answers, {
      'diet': 'Jain',
      'kids': true,
      'days': ['Fri', 'Sat'],
    });
    expect(back.people.first.arrivalAt, DateTime.utc(2027, 7, 16, 5));
    expect(back.people.first.departureAt, DateTime.utc(2027, 7, 19, 4, 59));
    expect(back.people.first.signUps, {'park'});
    expect(back.people.last.age, 9);
    // Something unreadable gives nothing, rather than a broken form.
    expect(RegistrationDraft.tryParse('nope'), isNull);
    expect(RegistrationDraft.tryParse(const {'people': 7}), isNull);
  });

  group('#244 editing', () {
    final editing = RegistrationFormSpec.fromMap({
      ...formMap(),
      'editable': 'all',
      'contactLine': const {'en': 'Call Nilesh at 312-555-0123'},
      'attending': [
        {
          'id': 'M2',
          'title': 'Breakfast',
          'startAt': DateTime.utc(2027, 7, 17, 13).millisecondsSinceEpoch,
          'endAt': null,
        },
      ],
      'current': {
        'groupName': 'Patel family',
        'email': 'asha@example.com',
        'phone': '+13125550100',
        'groupAnswers': const {'hotel': 'Hilton'},
        'people': [
          {
            'id': 'p1',
            'name': 'Asha Patel',
            'birthDate': '1980-03-01',
            'age': null,
            'answers': const {'diet': 'Jain'},
            'arrivalAt': DateTime.utc(2027, 7, 17, 16).millisecondsSinceEpoch,
            'departureAt': null,
            'signUps': const ['park'],
            'optOuts': const ['M2'],
          },
        ],
      },
    });

    test('reads the registration to edit, the sessions to opt out of and '
        'the contact line', () {
      expect(editing.editable, FormEditable.all);
      expect(editing.contactLine?.en, 'Call Nilesh at 312-555-0123');
      expect(editing.attending.single.id, 'M2');
      final current = editing.current!;
      expect(current.groupName, 'Patel family');
      expect(current.phone, '+13125550100');
      final asha = current.people.single;
      expect(asha.id, 'p1');
      expect(asha.arrivalAt, DateTime.utc(2027, 7, 17, 16));
      expect(asha.optOuts, {'M2'});
    });

    test('what is sent keeps each person\'s ID and opt-outs', () {
      final sent = editing.toSubmitMap(editing.current!);
      final person = (sent['people']! as List).single as Map<String, Object?>;
      expect(person['id'], 'p1');
      expect(person['optOuts'], ['M2']);
      expect(
        person['arrivalAt'],
        DateTime.utc(2027, 7, 17, 16).millisecondsSinceEpoch,
      );
    });

    test('after the deadline the form is the contact details only', () {
      final closed = RegistrationFormSpec.fromMap({
        ...formMap(),
        'editable': 'contact',
      });
      expect(closed.steps.map((s) => s.id), ['contact', 'review']);
    });

    test('a draft keeps IDs and opt-outs too', () {
      final back = RegistrationDraft.fromMap(editing.current!.toMap());
      expect(back.people.single.id, 'p1');
      expect(back.people.single.optOuts, {'M2'});
    });
  });

  group('waivers and consent (#246)', () {
    final waiverMaps = [
      {
        'id': 'park',
        'title': {'en': 'Park waiver'},
        'text': {'en': '[PLACEHOLDER]'},
        'version': 2,
        'appliesTo': {'kind': 'session', 'id': 'park'},
        'required': true,
        'requireLatest': true,
      },
      {
        'id': 'kids',
        'title': {'en': 'Kids club'},
        'text': {'en': '[PLACEHOLDER]'},
        'version': 1,
        'appliesTo': {'kind': 'category', 'id': 'child'},
        'required': false,
        'requireLatest': true,
      },
    ];
    RegistrationFormSpec spec() => RegistrationFormSpec.fromMap({
      ...formMap(blocks: {'waivers': true}),
      'waivers': waiverMaps,
    });
    const asha = PersonEntry(
      name: 'Asha',
      birthDate: '1980-03-01',
      answers: {'diet': 'Jain'},
      signUps: {'park'},
    );
    const dev = PersonEntry(
      name: 'Dev',
      birthDate: '2016-05-09',
      answers: {'diet': 'Jain', 'kids': true},
    );

    test('a Waivers step comes before Contact when the block is on', () {
      expect(
        spec().steps.map((s) => s.id),
        containsAllInOrder([
          FormStep.sessions,
          FormStep.waivers,
          FormStep.contact,
        ]),
      );
      final off = RegistrationFormSpec.fromMap({
        ...formMap(),
        'waivers': waiverMaps,
      });
      expect(off.steps.map((s) => s.id), isNot(contains(FormStep.waivers)));
      expect(off.waiversFor(asha), isEmpty);
    });

    test('Req 26: a waiver applies by session sign-up or category', () {
      expect(spec().waiversFor(asha).map((w) => w.id), ['park']);
      expect(spec().waiversFor(dev).map((w) => w.id), ['kids']);
    });

    test(
      'Req 28: an earlier version is asked again only when the latest is required',
      () {
        const accepted = PersonEntry(
          name: 'Asha',
          birthDate: '1980-03-01',
          signUps: {'park'},
          waiverVersions: {'park': 1},
        );
        expect(spec().waiversFor(accepted).map((w) => w.id), ['park']);
        const current = PersonEntry(
          name: 'Asha',
          birthDate: '1980-03-01',
          signUps: {'park'},
          waiverVersions: {'park': 2},
        );
        expect(spec().waiversFor(current), isEmpty);
      },
    );

    test(
      'Req 29: a required waiver is a problem until accepted; an optional one is not',
      () {
        const draft = RegistrationDraft(
          submissionId: 's1',
          groupAnswers: {'hotel': 'Hilton'},
          email: 'asha@example.com',
          people: [asha, dev],
        );
        expect(spec().problems(draft), [
          const FormProblem(FormStep.waivers, 'park', person: 0),
        ]);
        final accepted = draft.copyWith(
          people: [
            asha.copyWith(acceptWaivers: {'park'}),
            dev,
          ],
        );
        expect(spec().problems(accepted), isEmpty);
      },
    );

    test('what is sent carries accepted waivers that apply, and consent', () {
      final draft = RegistrationDraft(
        submissionId: 's1',
        email: 'asha@example.com',
        consentEmail: true,
        people: [
          // Kids club does not apply to Asha, so it is not sent.
          asha.copyWith(acceptWaivers: {'park', 'kids'}),
          dev.copyWith(acceptWaivers: {'kids'}),
        ],
      );
      final sent = spec().toSubmitMap(draft);
      final people = (sent['people']! as List).cast<Map<String, Object?>>();
      expect(people[0]['acceptWaivers'], ['park']);
      expect(people[1]['acceptWaivers'], ['kids']);
      expect(sent['consent'], {'email': true, 'sms': false});
    });

    test('a draft keeps acceptances and consent through a reload', () {
      final draft = RegistrationDraft(
        submissionId: 's1',
        consentSms: true,
        people: [
          asha.copyWith(acceptWaivers: {'park'}),
        ],
      );
      final back = RegistrationDraft.tryParse(draft.toMap())!;
      expect(back.consentSms, isTrue);
      expect(back.consentEmail, isFalse);
      expect(back.people.single.acceptWaivers, {'park'});
    });
  });

  group('photo consent (#247)', () {
    test('each answered person sends it; unanswered sends nothing', () {
      final spec = RegistrationFormSpec.fromMap(formMap());
      const draft = RegistrationDraft(
        submissionId: 's1',
        people: [
          PersonEntry(
            name: 'Asha',
            birthDate: '1980-03-01',
            photoConsent: true,
          ),
          PersonEntry(
            name: 'Dev',
            birthDate: '2016-05-09',
            photoConsent: false,
          ),
          PersonEntry(name: 'Jaya', birthDate: '1950-02-02'),
        ],
      );
      final people = (spec.toSubmitMap(draft)['people']! as List)
          .cast<Map<String, Object?>>();
      expect(people.map((p) => p['photoConsent']), [true, false, null]);
      expect(people[2].containsKey('photoConsent'), isFalse);
    });

    test('a draft and a registration to edit keep it', () {
      const draft = RegistrationDraft(
        submissionId: 's1',
        people: [PersonEntry(name: 'Dev', photoConsent: false)],
      );
      expect(
        RegistrationDraft.tryParse(draft.toMap())!.people.single.photoConsent,
        isFalse,
      );
      final spec = RegistrationFormSpec.fromMap({
        ...formMap(),
        'current': const {
          'people': [
            {'id': 'p1', 'name': 'Dev', 'photoConsent': true},
          ],
        },
      });
      expect(spec.current!.people.single.photoConsent, isTrue);
    });

    test('changing an age keeps everything else, the ID included', () {
      const p = PersonEntry(id: 'p1', name: 'Dev', age: 9, photoConsent: true);
      final older = p.copyWith(age: 10);
      expect((older.id, older.age, older.photoConsent), ('p1', 10, true));
      expect(p.copyWith(clearAge: true).age, isNull);
    });
  });

  group('donations (#331)', () {
    Map<String, Object?> money({
      bool donation = true,
      bool help = true,
      List<String> methods = const ['card', 'zelle'],
    }) => {
      'currency': 'USD',
      'prices': {
        'byCategory': {'adult': 15000},
      },
      'methods': methods,
      'processingHelp': help,
      'donation': {
        'on': donation,
        'heading': {'en': 'Help the convention', 'gu': 'સંમેલનને મદદ કરો'},
        'note': {'en': 'Every bit helps.'},
        'suggested': [2500, 5100, 10100, 25100],
      },
    };
    RegistrationFormSpec withMoney(Map<String, Object?> m, {Object? current}) =>
        RegistrationFormSpec.fromMap({
          ...formMap(),
          'money': m,
          'current': ?current,
          'editable': current == null ? null : 'all',
        });
    const draft = RegistrationDraft(
      submissionId: 's1',
      people: [PersonEntry(name: 'Amit', birthDate: '1980-03-01')],
      email: 'amit@example.com',
    );

    test('the Donation step comes before Review with the box on', () {
      final on = withMoney(money());
      expect(on.steps.map((s) => s.id).toList().sublist(4), [
        'contact',
        'donation',
        'review',
      ]);
      expect(on.money!.donation.heading!.gu, 'સંમેલનને મદદ કરો');
      expect(on.money!.donation.suggested, [2500, 5100, 10100, 25100]);
      expect(
        withMoney(money(donation: false)).steps.map((s) => s.id),
        isNot(contains('donation')),
      );
      expect(spec.steps.map((s) => s.id), isNot(contains('donation')));
    });

    test('editing never asks: changes come from My registration', () {
      final editing = withMoney(
        money(),
        current: {
          'people': [
            {'id': 'p1', 'name': 'Amit', 'birthDate': '1980-03-01'},
          ],
        },
      );
      expect(editing.steps.map((s) => s.id), isNot(contains('donation')));
      expect(
        editing.toSubmitMap(draft.copyWith(donation: 5100)),
        isNot(contains('donation')),
      );
    });

    test('nothing pre-selected sends nothing; a choice is sent as pledged', () {
      final s = withMoney(money());
      expect(s.toSubmitMap(draft), isNot(contains('donation')));
      expect(
        s.toSubmitMap(draft.copyWith(donation: 0)),
        isNot(contains('donation')),
      );
      expect(s.toSubmitMap(draft.copyWith(donation: 5100))['donation'], {
        'pledged': 5100,
      });
    });

    test('"Other amount" needs an amount above \$0', () {
      final s = withMoney(money());
      final other = draft.copyWith(donationOther: true);
      expect(
        s.problems(other),
        contains(const FormProblem(FormStep.donation, 'donation')),
      );
      expect(
        s.problems(other.copyWith(donation: 0)),
        contains(const FormProblem(FormStep.donation, 'donation')),
      );
      expect(
        s
            .problems(other.copyWith(donation: 3300))
            .where((p) => p.step == FormStep.donation),
        isEmpty,
      );
      expect(s.toSubmitMap(other)['donation'], isNull);
    });

    test('help with processing fees: offered with cards, never ticked, '
        'worked out on the fee and the donation', () {
      final s = withMoney(money());
      final chosen = draft.copyWith(donation: 5100);
      expect(s.processingHelpOffer(chosen, 30000), 1080);
      expect(s.processingHelpOf(chosen, 30000), 0);
      final ticked = chosen.copyWith(processingHelp: true);
      expect(s.processingHelpOf(ticked, 30000), 1080);
      expect(s.toSubmitMap(ticked)['donation'], {
        'pledged': 5100,
        'processingHelp': true,
      });
      expect(
        withMoney(money(help: false)).processingHelpOffer(chosen, 30000),
        0,
      );
      expect(
        withMoney(money(methods: ['zelle'])).processingHelpOffer(chosen, 30000),
        0,
      );
    });

    test('drafts keep the choice', () {
      final kept = RegistrationDraft.tryParse(
        draft
            .copyWith(donation: 3300, donationOther: true, processingHelp: true)
            .toMap(),
      )!;
      expect(
        (kept.donation, kept.donationOther, kept.processingHelp),
        (3300, true, true),
      );
      expect(RegistrationDraft.tryParse(draft.toMap())!.donation, isNull);
      expect(kept.copyWith(clearDonation: true).donation, isNull);
    });
  });
}
