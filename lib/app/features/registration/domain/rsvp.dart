import 'package:flutter/foundation.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/custom_field.dart';
import 'package:crewpoint_app/app/features/registration/domain/form_conditions.dart';
import 'package:crewpoint_app/app/features/registration/domain/public_event.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';

/// A guest's answer on a personal link (Spec #233 Req 47).
enum RsvpAnswer { yes, no, maybe }

RsvpAnswer? _answer(Object? raw) => switch (raw) {
  'yes' => RsvpAnswer.yes,
  'no' => RsvpAnswer.no,
  'maybe' => RsvpAnswer.maybe,
  _ => null,
};

Map<String, Object?> _map(Object? raw) =>
    raw is Map ? Map<String, Object?>.from(raw) : <String, Object?>{};

/// Someone in the party: an invited guest, or an extra guest of one.
@immutable
class RsvpGuest {
  const RsvpGuest({
    required this.id,
    required this.name,
    this.isChild = false,
    this.categoryId,
    this.guestOf,
    this.answer,
    this.answers = const {},
  });

  final String id;
  final String name;
  final bool isChild;
  final String? categoryId;

  /// The invited guest an extra guest came with; null for invited guests.
  final String? guestOf;

  /// Null until they answer.
  final RsvpAnswer? answer;

  /// Their answers to the form's questions, by question ID.
  final Map<String, Object?> answers;
}

/// What `getRsvp` returns for `/r/:token` (#252): the event's public view,
/// the party and the form's questions. A draft event carries only [state].
@immutable
class RsvpView {
  const RsvpView({
    required this.state,
    required this.event,
    this.groupName = '',
    this.guests = const [],
    this.groupAnswers = const {},
    this.extraGuests = 0,
    this.fields = const [],
    this.conditions = const {},
    this.categories = const [],
    this.answered = false,
  });

  factory RsvpView.fromMap(Map<String, Object?> data) {
    final event = PublicEvent.fromMap(Map<String, dynamic>.from(data));
    final conditions = data['conditions'];
    return RsvpView(
      state: event.state,
      event: event,
      groupName: data['groupName'] as String? ?? '',
      guests: [
        for (final raw in (data['guests'] as List?) ?? const [])
          if (raw is Map && raw['id'] is String)
            RsvpGuest(
              id: raw['id'] as String,
              name: raw['name'] as String? ?? '',
              isChild: raw['isChild'] == true,
              categoryId: raw['categoryId'] as String?,
              guestOf: raw['guestOf'] as String?,
              answer: _answer(raw['answer']),
              answers: _map(raw['answers']),
            ),
      ],
      groupAnswers: _map(data['groupAnswers']),
      extraGuests: (data['extraGuests'] as num?)?.toInt() ?? 0,
      fields: [
        for (final raw in (data['fields'] as List?) ?? const [])
          if (raw is Map && raw['id'] is String)
            CustomField.fromFirestore(
              raw['id'] as String,
              Map<String, dynamic>.from(raw),
            ),
      ],
      conditions: {
        if (conditions is Map)
          for (final e in conditions.entries)
            if (e.key is String && FieldCondition.tryParse(e.value) != null)
              e.key as String: FieldCondition.tryParse(e.value)!,
      },
      categories: [
        for (final raw in (data['categories'] as List?) ?? const [])
          ?EventCategory.tryParse(raw),
      ],
      answered: data['answered'] == true,
    );
  }

  final PublicEventState state;
  final PublicEvent event;
  final String groupName;
  final List<RsvpGuest> guests;
  final Map<String, Object?> groupAnswers;

  /// How many extra guests the party may bring.
  final int extraGuests;
  final List<CustomField> fields;
  final Map<String, FieldCondition> conditions;
  final List<EventCategory> categories;

  /// Whether the party has answered before.
  final bool answered;

  List<RsvpGuest> get invited => [
    for (final g in guests)
      if (g.guestOf == null) g,
  ];

  List<RsvpGuest> extrasOf(String guestId) => [
    for (final g in guests)
      if (g.guestOf == guestId) g,
  ];

  RsvpGuest? guest(String id) {
    for (final g in guests) {
      if (g.id == id) return g;
    }
    return null;
  }

  List<CustomField> get personFields => [
    for (final f in fields)
      if (f.scope == FieldScope.participant) f,
  ];

  List<CustomField> get groupFields => [
    for (final f in fields)
      if (f.scope == FieldScope.group) f,
  ];

  /// Whether answers may change now: open, before the deadline.
  bool get editable => state == PublicEventState.open;
}

/// An extra guest on the form: [id] once saved; an empty [name] means the
/// name is not known yet, saved as "Guest of …". [tag] stays the same
/// through edits, so the screen keeps each card's field as it is typed in.
@immutable
class RsvpExtraEntry {
  RsvpExtraEntry({
    this.id,
    this.name = '',
    required this.guestOf,
    this.answers = const {},
    Object? tag,
  }) : tag = tag ?? id ?? Object();

  final String? id;
  final String name;
  final String guestOf;
  final Map<String, Object?> answers;
  final Object tag;

  RsvpExtraEntry copyWith({String? name, Map<String, Object?>? answers}) =>
      RsvpExtraEntry(
        id: id,
        name: name ?? this.name,
        guestOf: guestOf,
        answers: answers ?? this.answers,
        tag: tag,
      );
}

/// The answers a guest is giving on a personal link (Req 47-49).
@immutable
class RsvpDraft {
  const RsvpDraft({
    this.answers = const {},
    this.people = const {},
    this.extras = const [],
    this.groupAnswers = const {},
  });

  /// From what the party saved before.
  factory RsvpDraft.from(RsvpView view) => RsvpDraft(
    answers: {
      for (final g in view.invited)
        if (g.answer != null) g.id: g.answer!,
    },
    people: {for (final g in view.invited) g.id: g.answers},
    extras: [
      for (final g in view.guests)
        if (g.guestOf != null)
          RsvpExtraEntry(
            id: g.id,
            name: g.name,
            guestOf: g.guestOf!,
            answers: g.answers,
          ),
    ],
    groupAnswers: view.groupAnswers,
  );

  /// Each invited guest's answer, by ID; missing until given.
  final Map<String, RsvpAnswer> answers;

  /// Each invited guest's answers to the form's questions.
  final Map<String, Map<String, Object?>> people;
  final List<RsvpExtraEntry> extras;
  final Map<String, Object?> groupAnswers;

  RsvpDraft _copy({
    Map<String, RsvpAnswer>? answers,
    Map<String, Map<String, Object?>>? people,
    List<RsvpExtraEntry>? extras,
    Map<String, Object?>? groupAnswers,
  }) => RsvpDraft(
    answers: answers ?? this.answers,
    people: people ?? this.people,
    extras: extras ?? this.extras,
    groupAnswers: groupAnswers ?? this.groupAnswers,
  );

  /// [guestId] answers [answer]; anyone not coming takes their extras.
  RsvpDraft answer(String guestId, RsvpAnswer answer) => _copy(
    answers: {...answers, guestId: answer},
    extras: answer == RsvpAnswer.yes
        ? extras
        : [
            for (final e in extras)
              if (e.guestOf != guestId) e,
          ],
  );

  RsvpDraft setAnswer(String guestId, String fieldId, Object? value) => _copy(
    people: {
      ...people,
      guestId: {...?people[guestId], fieldId: value},
    },
  );

  RsvpDraft addExtra(String hostId) => _copy(
    extras: [
      ...extras,
      RsvpExtraEntry(guestOf: hostId),
    ],
  );

  RsvpDraft removeExtra(int index) =>
      _copy(extras: [...extras]..removeAt(index));

  RsvpDraft setExtraName(int index, String name) =>
      _copy(extras: [...extras]..[index] = extras[index].copyWith(name: name));

  RsvpDraft setExtraAnswer(int index, String fieldId, Object? value) => _copy(
    extras: [...extras]
      ..[index] = extras[index].copyWith(
        answers: {...extras[index].answers, fieldId: value},
      ),
  );

  RsvpDraft setGroupAnswer(String fieldId, Object? value) =>
      _copy(groupAnswers: {...groupAnswers, fieldId: value});

  /// The person questions shown to [guestId], or to an extra guest when
  /// [extraIndex] is given.
  List<CustomField> questionsFor(
    RsvpView view,
    String guestId, {
    int? extraIndex,
  }) {
    final guest = view.guest(guestId);
    final answers = extraIndex == null
        ? people[guestId] ?? const <String, Object?>{}
        : extras[extraIndex].answers;
    return [
      for (final f in view.personFields)
        if (isShown(
          view.conditions[f.id],
          categoryId: extraIndex == null ? guest?.categoryId : null,
          answers: answers,
        ))
          f,
    ];
  }

  /// Whether [guestId] is asked questions: coming, or maybe.
  bool asked(String guestId) =>
      answers[guestId] == RsvpAnswer.yes ||
      answers[guestId] == RsvpAnswer.maybe;

  static bool _empty(Object? v) =>
      v == null || v == '' || (v is List && v.isEmpty);

  /// What needs checking before saving, as the server names it:
  /// `people.{id}.{fieldId}`, `extras`, `extras.{i}.{fieldId}`,
  /// `group.{fieldId}`. Required questions are required only for Yes.
  List<String> problems(RsvpView view) {
    final out = <String>[];
    for (final g in view.invited) {
      if (answers[g.id] != RsvpAnswer.yes) continue;
      for (final f in questionsFor(view, g.id)) {
        if (f.required && _empty(people[g.id]?[f.id])) {
          out.add('people.${g.id}.${f.id}');
        }
      }
    }
    if (extras.length > view.extraGuests) out.add('extras');
    for (var i = 0; i < extras.length; i++) {
      for (final f in questionsFor(view, extras[i].guestOf, extraIndex: i)) {
        if (f.required && _empty(extras[i].answers[f.id])) {
          out.add('extras.$i.${f.id}');
        }
      }
    }
    if (answers.values.contains(RsvpAnswer.yes)) {
      for (final f in view.groupFields) {
        if (f.required &&
            isShown(
              view.conditions[f.id],
              categoryId: null,
              answers: groupAnswers,
            ) &&
            _empty(groupAnswers[f.id])) {
          out.add('group.${f.id}');
        }
      }
    }
    return out;
  }

  /// What `saveRsvp` takes. An extra guest without a name is sent as
  /// [unnamed] of their host's name, in the guest's language.
  Map<String, Object?> toSaveMap({
    required String token,
    required RsvpView view,
    required String Function(String hostName) unnamed,
  }) {
    Map<String, Object?> shown(
      List<CustomField> fields,
      Map<String, Object?> a,
    ) => {
      for (final f in fields)
        if (!_empty(a[f.id])) f.id: a[f.id],
    };
    return {
      'token': token,
      'answers': {for (final e in answers.entries) e.key: e.value.name},
      'people': {
        for (final g in view.invited)
          if (asked(g.id))
            g.id: shown(questionsFor(view, g.id), people[g.id] ?? const {}),
      },
      'extras': [
        for (var i = 0; i < extras.length; i++)
          {
            'id': ?extras[i].id,
            'name': extras[i].name.trim().isEmpty
                ? unnamed(view.guest(extras[i].guestOf)?.name ?? '')
                : extras[i].name.trim(),
            'guestOf': extras[i].guestOf,
            'answers': shown(
              questionsFor(view, extras[i].guestOf, extraIndex: i),
              extras[i].answers,
            ),
          },
      ],
      'groupAnswers': shown([
        for (final f in view.groupFields)
          if (isShown(
            view.conditions[f.id],
            categoryId: null,
            answers: groupAnswers,
          ))
            f,
      ], groupAnswers),
    };
  }
}

/// What a save on a personal link counted.
typedef RsvpSaved = ({int yes, int maybe, int no});

/// What the committee does to a group's personal link (Req 13, 49).
enum RsvpLinkAction { create, replace, turnOff, setExtraGuests }

/// A group's personal link as the committee sees it (#252).
@immutable
class RsvpLinkState {
  const RsvpLinkState({
    this.active = false,
    this.link,
    this.createdAt,
    this.sentAt,
    this.openedAt,
    this.answeredAt,
    this.extraGuests,
    this.defaultExtraGuests = 0,
  });

  factory RsvpLinkState.fromMap(Map<String, Object?> data) {
    DateTime? time(Object? raw) => raw is num
        ? DateTime.fromMillisecondsSinceEpoch(raw.toInt(), isUtc: true)
        : null;
    return RsvpLinkState(
      active: data['active'] == true,
      link: data['link'] as String?,
      createdAt: time(data['createdAt']),
      sentAt: time(data['sentAt']),
      openedAt: time(data['openedAt']),
      answeredAt: time(data['answeredAt']),
      extraGuests: (data['extraGuests'] as num?)?.toInt(),
      defaultExtraGuests: (data['defaultExtraGuests'] as num?)?.toInt() ?? 0,
    );
  }

  final bool active;

  /// The link to send, while [active].
  final String? link;
  final DateTime? createdAt;

  /// When an invitation or reminder was first emailed (#253).
  final DateTime? sentAt;
  final DateTime? openedAt;
  final DateTime? answeredAt;

  RsvpDelivery get delivery => RsvpDelivery.of(
    sentAt: sentAt,
    openedAt: openedAt,
    answeredAt: answeredAt,
  );

  /// This group's own number of extra guests; null means the event's.
  final int? extraGuests;
  final int defaultExtraGuests;

  int get allowedExtraGuests => extraGuests ?? defaultExtraGuests;
}

/// How far a personal link has got (Spec #233 Req 13b; #253).
enum RsvpDelivery {
  notSent,
  sent,
  opened,
  answered;

  /// Answered beats Opened beats Sent beats Not sent, as `deliveryState`
  /// in `functions/src/registration/rsvp.ts`.
  static RsvpDelivery of({
    Object? sentAt,
    Object? openedAt,
    Object? answeredAt,
  }) => answeredAt != null
      ? answered
      : openedAt != null
      ? opened
      : sentAt != null
      ? sent
      : notSent;

  static RsvpDelivery parse(Object? raw) =>
      values.firstWhere((v) => v.name == raw, orElse: () => notSent);
}

/// One group's personal link in the committee's list (`listRsvpLinks`).
class RsvpLinkRow {
  const RsvpLinkRow({
    required this.groupId,
    required this.groupName,
    required this.link,
    this.delivery = RsvpDelivery.notSent,
    this.contactName = '',
    this.hasEmail = false,
    this.email,
    this.phone,
  });

  factory RsvpLinkRow.fromMap(Map<String, Object?> data) => RsvpLinkRow(
    groupId: data['groupId'] as String? ?? '',
    groupName: data['groupName'] as String? ?? '',
    link: data['link'] as String? ?? '',
    delivery: RsvpDelivery.parse(data['state']),
    contactName: data['contactName'] as String? ?? '',
    hasEmail: data['hasEmail'] == true,
    email: data['email'] as String?,
    phone: data['phone'] as String?,
  );

  final String groupId;
  final String groupName;
  final String link;
  final RsvpDelivery delivery;

  /// The first invited person with an email or phone; empty when none.
  final String contactName;
  final bool hasEmail;

  /// Only for someone who may read private details.
  final String? email;
  final String? phone;
}

/// Every group with a personal link, and how many could still have one.
class RsvpLinkList {
  const RsvpLinkList({this.groups = const [], this.withoutLink = 0});

  factory RsvpLinkList.fromMap(Map<String, Object?> data) => RsvpLinkList(
    groups: [
      for (final g in data['groups'] as List? ?? const [])
        RsvpLinkRow.fromMap(Map<String, Object?>.from(g as Map)),
    ],
    withoutLink: (data['withoutLink'] as num?)?.toInt() ?? 0,
  );

  final List<RsvpLinkRow> groups;
  final int withoutLink;

  int count(RsvpDelivery state) =>
      groups.where((g) => g.delivery == state).length;

  List<RsvpLinkRow> only(RsvpDelivery? state) => state == null
      ? groups
      : [
          for (final g in groups)
            if (g.delivery == state) g,
        ];
}

/// How many groups an email went to, and how many had no address.
typedef RsvpSendResult = ({int sent, int noEmail});
