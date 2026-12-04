import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// The key unanswered fields and people with no category count under.
const noAnswer = '_none';

/// How many people, by category and by each choice or yes/no field.
@immutable
class CountTally {
  const CountTally({
    this.total = 0,
    this.byCategory = const {},
    this.byField = const {},
  });

  factory CountTally.fromMap(Object? raw) {
    if (raw is! Map) return const CountTally();
    Map<String, int> counts(Object? m) => {
      if (m is Map)
        for (final e in m.entries)
          if (e.key is String && e.value is num)
            e.key as String: (e.value as num).toInt(),
    };
    final fields = raw['byField'];
    return CountTally(
      total: (raw['total'] as num?)?.toInt() ?? 0,
      byCategory: counts(raw['byCategory']),
      byField: {
        if (fields is Map)
          for (final e in fields.entries)
            if (e.key is String) e.key as String: counts(e.value),
      },
    );
  }

  final int total;
  final Map<String, int> byCategory;
  final Map<String, Map<String, int>> byField;

  /// A field's counts, largest first, with unanswered last.
  List<MapEntry<String, int>> sorted(String fieldId) =>
      _sorted(byField[fieldId]);

  List<MapEntry<String, int>> get categoriesSorted => _sorted(byCategory);

  static List<MapEntry<String, int>> _sorted(Map<String, int>? counts) =>
      (counts?.entries.toList() ?? [])..sort((a, b) {
        if (a.key == noAnswer) return 1;
        if (b.key == noAnswer) return -1;
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
}

typedef GroupsAndPeople = ({int groups, int people});

/// Registrations not yet confirmed (Spec #233 Req 4a): drafts, pending
/// review and the waitlist, each in groups and people. They are left out of
/// every other count.
@immutable
class NotConfirmed {
  const NotConfirmed({
    this.draft = (groups: 0, people: 0),
    this.pending = (groups: 0, people: 0),
    this.waitlisted = (groups: 0, people: 0),
  });

  factory NotConfirmed.fromMap(Object? raw) {
    GroupsAndPeople read(Object? v) => v is Map
        ? (
            groups: (v['groups'] as num?)?.toInt() ?? 0,
            people: (v['people'] as num?)?.toInt() ?? 0,
          )
        : (groups: 0, people: 0);
    if (raw is! Map) return const NotConfirmed();
    return NotConfirmed(
      draft: read(raw['draft']),
      pending: read(raw['pending']),
      waitlisted: read(raw['waitlisted']),
    );
  }

  final GroupsAndPeople draft;
  final GroupsAndPeople pending;
  final GroupsAndPeople waitlisted;

  int get groups => draft.groups + pending.groups + waitlisted.groups;
  int get people => draft.people + pending.people + waitlisted.people;
  bool get isEmpty => groups == 0 && people == 0;
}

/// `events/{id}/stats/current` (Req 52): counts for the event and each
/// session, worked out on the server, with when they were last updated.
@immutable
class EventStats {
  const EventStats({
    this.updatedAt,
    this.event = const CountTally(),
    this.groups = 0,
    this.sessions = const {},
    this.notConfirmed = const NotConfirmed(),
    this.photoConsent,
    this.rsvp,
  });

  factory EventStats.fromFirestore(Map<String, dynamic> data) {
    final event = data['event'];
    final sessions = data['sessions'];
    final updated = data['updatedAt'];
    return EventStats(
      updatedAt: updated is Timestamp ? updated.toDate().toUtc() : null,
      event: CountTally.fromMap(event),
      groups: event is Map ? (event['groups'] as num?)?.toInt() ?? 0 : 0,
      sessions: {
        if (sessions is Map)
          for (final e in sessions.entries)
            if (e.key is String) e.key as String: CountTally.fromMap(e.value),
      },
      notConfirmed: NotConfirmed.fromMap(data['notConfirmed']),
      photoConsent: switch (data['photoConsent']) {
        final Map<Object?, Object?> p => (
          yes: (p['yes'] as num?)?.toInt() ?? 0,
          no: (p['no'] as num?)?.toInt() ?? 0,
          unanswered: (p['unanswered'] as num?)?.toInt() ?? 0,
        ),
        _ => null,
      },
      rsvp: switch (data['rsvp']) {
        final Map<Object?, Object?> r => (
          yes: (r['yes'] as num?)?.toInt() ?? 0,
          maybe: (r['maybe'] as num?)?.toInt() ?? 0,
          no: (r['no'] as num?)?.toInt() ?? 0,
          notAnswered: (r['notAnswered'] as num?)?.toInt() ?? 0,
        ),
        _ => null,
      },
    );
  }

  final DateTime? updatedAt;
  final CountTally event;

  /// Groups with anyone still attending.
  final int groups;
  final Map<String, CountTally> sessions;

  /// Registrations not yet confirmed, apart from every other count.
  final NotConfirmed notConfirmed;

  /// Photo and video consent totals (#247), once the server keeps the
  /// list; null before.
  final ({int yes, int no, int unanswered})? photoConsent;

  /// Answers on personal links (#252, Req 48), when anyone is on one; only
  /// Yes is in the other counts.
  final ({int yes, int maybe, int no, int notAnswered})? rsvp;
}
