import 'package:flutter/foundation.dart';

/// Likely duplicates (Spec #233 Req 38-42; #250), from `getDuplicates`.

DateTime? _time(Object? v) => v is num
    ? DateTime.fromMillisecondsSinceEpoch(v.toInt(), isUtc: true)
    : null;

/// The pair's ID for two registrations, as the server names it.
String duplicatePairId(String a, String b) => ([a, b]..sort()).join('__');

@immutable
class DuplicatePerson {
  const DuplicatePerson({
    required this.id,
    required this.name,
    this.categoryId,
  });

  final String id;
  final String name;

  /// Their age band; never a birth date.
  final String? categoryId;
}

/// One registration of a pair, as the committee compares it.
@immutable
class DuplicateSide {
  const DuplicateSide({
    required this.registrationId,
    required this.status,
    this.groupName = '',
    this.contactName = '',
    this.submittedAt,
    this.people = const [],
  });

  static DuplicateSide? tryParse(Object? raw) {
    if (raw is! Map || raw['registrationId'] is! String) return null;
    return DuplicateSide(
      registrationId: raw['registrationId'] as String,
      status: raw['status'] as String? ?? 'submitted',
      groupName: raw['groupName'] as String? ?? '',
      contactName: raw['contactName'] as String? ?? '',
      submittedAt: _time(raw['submittedAt']),
      people: [
        for (final p in (raw['people'] as List?) ?? const [])
          if (p is Map && p['id'] is String)
            DuplicatePerson(
              id: p['id'] as String,
              name: p['name'] as String? ?? '',
              categoryId: p['categoryId'] as String?,
            ),
      ],
    );
  }

  final String registrationId;
  final String status;
  final String groupName;
  final String contactName;
  final DateTime? submittedAt;
  final List<DuplicatePerson> people;
}

/// Two registrations that may be the same, and the people matched: each
/// match's `a` is in [a], its `b` in [b].
@immutable
class DuplicatePair {
  const DuplicatePair({
    required this.pairId,
    required this.a,
    required this.b,
    this.matches = const [],
  });

  static DuplicatePair? tryParse(Object? raw) {
    if (raw is! Map || raw['pairId'] is! String) return null;
    final a = DuplicateSide.tryParse(raw['a']);
    final b = DuplicateSide.tryParse(raw['b']);
    if (a == null || b == null) return null;
    return DuplicatePair(
      pairId: raw['pairId'] as String,
      a: a,
      b: b,
      matches: [
        for (final m in (raw['matches'] as List?) ?? const [])
          if (m is Map && m['a'] is String && m['b'] is String)
            (a: m['a'] as String, b: m['b'] as String),
      ],
    );
  }

  final String pairId;
  final DuplicateSide a;
  final DuplicateSide b;
  final List<({String a, String b})> matches;
}

/// What the committee chose on the merge screen (Req 39): which side to
/// keep, and for each person on the other side the kept person they are,
/// or none for someone new who moves across.
@immutable
class MergeChoice {
  const MergeChoice._(this.pair, this.keepA, this.sameAs);

  /// Starts keeping the earlier registration, with the matcher's people.
  factory MergeChoice.start(DuplicatePair pair) {
    final aFirst = _earlier(pair.a, pair.b);
    return MergeChoice._(pair, aFirst, _suggested(pair, keepA: aFirst));
  }

  final DuplicatePair pair;
  final bool keepA;

  /// The other side's person ID to the kept person ID they are.
  final Map<String, String> sameAs;

  DuplicateSide get keep => keepA ? pair.a : pair.b;
  DuplicateSide get other => keepA ? pair.b : pair.a;

  /// Keeps the other side, starting again from the matcher's people.
  MergeChoice keeping({required bool a}) =>
      MergeChoice._(pair, a, _suggested(pair, keepA: a));

  /// Marks the other side's [personId] as the kept [keepId], or as someone
  /// new with null. A kept person is matched at most once.
  MergeChoice mark(String personId, String? keepId) {
    final next = {
      for (final e in sameAs.entries)
        if (e.key != personId && e.value != keepId) e.key: e.value,
    };
    if (keepId != null) next[personId] = keepId;
    return MergeChoice._(pair, keepA, next);
  }

  /// The other side's people who move across as new.
  List<DuplicatePerson> get moving => [
    for (final p in other.people)
      if (!sameAs.containsKey(p.id)) p,
  ];

  /// The `same` list for `mergeRegistrations`.
  List<({String keep, String merge})> get same => [
    for (final p in other.people)
      if (sameAs[p.id] case final keepId?) (keep: keepId, merge: p.id),
  ];

  static bool _earlier(DuplicateSide a, DuplicateSide b) {
    final at = a.submittedAt;
    final bt = b.submittedAt;
    if (at == null || bt == null) return true;
    return !bt.isBefore(at);
  }

  static Map<String, String> _suggested(
    DuplicatePair pair, {
    required bool keepA,
  }) {
    final out = <String, String>{};
    final used = <String>{};
    for (final m in pair.matches) {
      final keepId = keepA ? m.a : m.b;
      final otherId = keepA ? m.b : m.a;
      if (out.containsKey(otherId) || used.contains(keepId)) continue;
      out[otherId] = keepId;
      used.add(keepId);
    }
    return out;
  }
}
