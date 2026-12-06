import 'package:flutter/foundation.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/expense_access.dart';
import 'package:crewpoint_app/app/core/format/event_time.dart';
import 'package:crewpoint_app/app/core/labels/label_resolver.dart';
import 'package:crewpoint_app/app/features/schedule/domain/models/attendance.dart';

/// A place an event happens (Req 49). Without an address its location is to
/// be announced. [mapUrl] is the organizer's own map link; without one the
/// address is searched. [directions] is free text, such as where to park.
class EventVenue {
  const EventVenue({
    required this.id,
    required this.name,
    this.address,
    this.mapUrl,
    this.directions,
  });

  factory EventVenue.fromMap(Map<String, dynamic> map) => EventVenue(
    id: (map['id'] as String?) ?? '',
    name: (map['name'] as String?) ?? '',
    address: map['address'] as String?,
    mapUrl: map['mapUrl'] as String?,
    directions: map['directions'] as String?,
  );

  final String id;
  final String name;
  final String? address;
  final String? mapUrl;
  final String? directions;

  /// Whether the address is still to be announced.
  bool get addressTba => address == null || address!.trim().isEmpty;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'address': address,
    'mapUrl': mapUrl,
    'directions': directions,
  };

  @override
  bool operator ==(Object other) =>
      other is EventVenue &&
      other.id == id &&
      other.name == name &&
      other.address == address &&
      other.mapUrl == mapUrl &&
      other.directions == directions;

  @override
  int get hashCode => Object.hash(id, name, address, mapUrl, directions);
}

/// Event status (Req 19).
enum EventStatus {
  /// Visible only to `event.manage`, and nobody can join.
  draft,

  /// Visible to members and open to joining.
  published,

  /// Set automatically from the start time, or by hand.
  live,

  /// Set automatically after the end time, or by hand. Settlements, expenses
  /// and chat stay open, and everything else is read-only except to
  /// `event.manage`.
  ended,

  /// Set by hand, and read-only for everyone. `event.manage` can restore it.
  archived;

  /// Reads a stored status. An event from before these statuses is `active`,
  /// which means `ended` if its end date has passed, or else `published`.
  static EventStatus fromStored(
    String? value,
    DateTime? endDate,
    DateTime now,
  ) => switch (value) {
    'draft' => draft,
    'published' => published,
    'live' => live,
    'ended' => ended,
    'archived' => archived,
    _ => (endDate != null && !endDate.isAfter(now)) ? ended : published,
  };
}

/// An event's cover photo (Spec #186 Req 41–43): where it sits in Storage
/// and when it last changed, which keys the cached copy so a replaced photo
/// never shows stale.
@immutable
class EventCover {
  const EventCover({required this.path, required this.updatedAt});

  /// Only ever `events/{eventId}/cover.jpg`.
  static String pathFor(String eventId) => 'events/$eventId/cover.jpg';

  final String path;
  final DateTime updatedAt;

  @override
  bool operator ==(Object other) =>
      other is EventCover && other.path == path && other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(path, updatedAt);
}

/// Domain model for an event.
class EventModel {
  const EventModel({
    required this.id,
    required this.title,
    required this.creatorId,
    this.description,
    this.templateId = defaultTemplateId,
    this.displayType,
    this.organizerId,
    this.timeZone = defaultTimeZone,
    this.venues = const [],
    this.languages = defaultLanguages,
    this.modules = defaultModules,
    this.labels = const {},
    this.settings = const {},
    this.capacity,
    this.memberLimit,
    int? memberCount,
    this.dateOnly = false,
    this.startDate,
    this.endDate,
    this.adminIds = const [],
    this.memberIds = const [],
    this.status = EventStatus.published,
    this.currency = 'USD',
    this.createdAt,
    this.updatedAt,
    this.viewerId,
    this.myRoleIds,
    this.myPermissions,
    this.cover,
    this.titleGu,
    this.descriptionGu,
  }) : _memberCount = memberCount;

  /// The cover photo, or null for none (a missing field).
  final EventCover? cover;

  /// The name and description in Gujarati (#254), stored as
  /// `translations.gu`; null or blank means English shows.
  final String? titleGu;
  final String? descriptionGu;

  static String? _filled(String? v) => v == null || v.trim().isEmpty ? null : v;

  /// The name in [language] (`context.languageCode` on translated screens).
  String titleIn(String language) =>
      (language == 'gu' ? _filled(titleGu) : null) ?? title;

  /// The description in [language], or null when there is none.
  String? descriptionIn(String language) =>
      (language == 'gu' ? _filled(descriptionGu) : null) ?? description;

  /// `translations` as stored on the event: only the Gujarati that is there.
  Map<String, Map<String, String>> get translations {
    final gu = <String, String>{
      'title': ?_filled(titleGu),
      'description': ?_filled(descriptionGu),
    };
    return gu.isEmpty ? const {} : {'gu': gu};
  }

  /// Reads [translations] as stored on the event.
  static ({String? titleGu, String? descriptionGu}) parseTranslations(
    Object? raw,
  ) {
    final gu = raw is Map ? raw['gu'] : null;
    String? text(Object? v) => v is String ? _filled(v) : null;
    return gu is Map
        ? (titleGu: text(gu['title']), descriptionGu: text(gu['description']))
        : (titleGu: null, descriptionGu: null);
  }

  static const defaultTemplateId = 'blank';
  static const defaultTimeZone = 'UTC';
  static const defaultLanguages = ['en'];
  static const defaultModules = {
    'tasks': true,
    'budget': true,
    'chat': true,
    'schedule': true,
  };

  final String id;
  final String title;
  final String? description;
  final String templateId;

  /// The name of the old event type, kept as display text only (Req 21). Newer
  /// events have none.
  final String? displayType;

  /// Null on an event from before organizers.
  final String? organizerId;
  final String timeZone;
  final List<EventVenue> venues;
  final List<String> languages;
  final Map<String, bool> modules;
  final Map<String, dynamic> labels;
  final Map<String, dynamic> settings;

  /// How many people can attend, with or without an account. Not enforced in
  /// Stage 1. Null means not set.
  final int? capacity;

  /// How many people can log in to the event. Null means unlimited.
  final int? memberLimit;

  final int? _memberCount;

  /// How many people are in the event: the server's `memberCount`, or the
  /// member array on older events (Req 43a).
  int get memberCount => _memberCount ?? memberIds.length;

  /// Whether [startDate] and [endDate] are calendar dates, stored as midnight
  /// UTC so they stay on the chosen date in every zone. False on older events,
  /// whose dates are midnight on the device that created them.
  final bool dateOnly;
  final String creatorId;
  final DateTime? startDate;
  final DateTime? endDate;
  final List<String> adminIds;
  final List<String> memberIds;
  final EventStatus status;
  final String currency;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Who [myRoleIds] and [myPermissions] belong to: the signed-in person, read
  /// from their member document (Req 25). Null when there is none, such as an
  /// event built in a test from the old arrays.
  final String? viewerId;
  final List<String>? myRoleIds;
  final Set<String>? myPermissions;

  /// This event's words for each concept.
  LabelResolver get words => LabelResolver(labels);

  /// The event's words in [language], for translated screens
  /// (`context.languageCode`; Spec #233 Req 58).
  LabelResolver wordsIn(String language) =>
      LabelResolver(labels, language: language);

  /// [displayType] with a capital letter, or null when there is none.
  String? get typeLabel {
    final type = displayType;
    if (type == null || type.isEmpty) return null;
    return '${type[0].toUpperCase()}${type.substring(1)}';
  }

  /// Whether [uid] holds `event.manage`.
  bool canManage(String uid) => can(uid, 'event.manage');

  /// Whether [uid] holds [permission]. For the viewer, this is their member
  /// document, so it changes live with their roles. For anyone else, or an
  /// event with no member document, it maps the old arrays as the server's
  /// fallback does: creator as Owner, admins as Admin, others as Participant.
  bool can(String uid, String permission) {
    final mine = myPermissions;
    if (uid == viewerId && mine != null) return mine.contains(permission);
    return _legacyPermissions(uid).contains(permission);
  }

  Set<String> _legacyPermissions(String uid) {
    if (creatorId == uid) return _everything;
    if (adminIds.contains(uid)) return _adminPermissions;
    if (memberIds.contains(uid)) {
      return {
        'group.readOwn',
        'chat.send',
        if (expenseAccess.readsAll(uid, const ['participant']))
          'expenses.readAll',
      };
    }
    return const {};
  }

  /// Who reads every expense (Req 38), from `settings.expenseAccess`.
  ExpenseAccess get expenseAccess =>
      ExpenseAccess.fromMap(settings['expenseAccess']);

  /// [uid]'s roles, from their member document or the old arrays.
  List<String> rolesOf(String uid) {
    final mine = myRoleIds;
    if (uid == viewerId && mine != null) return mine;
    if (creatorId == uid) return const ['owner'];
    if (adminIds.contains(uid)) return const ['admin'];
    if (memberIds.contains(uid)) return const ['participant'];
    return const [];
  }

  /// Adding your own expense and creating tasks are open to every member
  /// except those holding only Observer or Vendor (Req 34).
  bool contributes(String uid) =>
      rolesOf(uid).any((r) => r != 'observer' && r != 'vendor');

  /// Whether [uid] reads every task, or only those assigned to them, as a
  /// Vendor or Observer does unless their role holds `tasks.manage` (Req 32).
  /// Mirrors `readsTask` in `firestore.rules`.
  bool readsAllTasks(String uid) =>
      contributes(uid) || can(uid, 'tasks.manage');

  /// Whether [uid] reads every expense, or only those they paid or share in
  /// (Req 38). The server puts `expenses.readAll` on member documents from the
  /// event's expense access setting; `money.read` always reads them all.
  bool readsAllExpenses(String uid) =>
      can(uid, 'money.read') || can(uid, 'expenses.readAll');

  /// Reading chat needs `chat.send` (Req 32).
  bool readsChat(String uid) => can(uid, 'chat.send');

  /// The same event, seen by [viewerId] with these roles and permissions.
  EventModel copyWithAccess({
    required String viewerId,
    required List<String> roleIds,
    required Set<String> permissions,
  }) =>
      _copy(viewerId: viewerId, myRoleIds: roleIds, myPermissions: permissions);

  /// The dates to show or edit, as local dates.
  DateTime? get displayStart => _display(startDate);
  DateTime? get displayEnd => _display(endDate);

  DateTime? _display(DateTime? date) {
    if (date == null) return null;
    if (!dateOnly) return date.toLocal();
    final utc = date.toUtc();
    return DateTime(utc.year, utc.month, utc.day);
  }

  /// [instant] as the clock reads where the event is.
  DateTime inZone(DateTime instant) => inEventZone(instant, timeZone);

  /// The instant a chosen calendar day starts where the event is.
  DateTime startOfDay(DateTime picked) =>
      eventLocalToUtc(picked.year, picked.month, picked.day, timeZone);

  /// The calendar day [instant] falls on where the event is, as a local date.
  DateTime calendarDay(DateTime instant) {
    final there = inZone(instant);
    return DateTime(there.year, there.month, there.day);
  }

  /// Whether the event's last day is over where the event is.
  bool isPast(DateTime now) {
    final last = dateOnly ? displayEnd ?? displayStart : null;
    if (last != null) return last.isBefore(calendarDay(now));
    final boundary = endDate ?? startDate;
    if (boundary == null) return false;
    return boundary.isBefore(DateTime(now.year, now.month, now.day));
  }

  /// A module is on unless turned off, so events from before modules keep
  /// working. Turning one off keeps its data.
  bool isModuleOn(String module) => modules[module] ?? true;

  /// A draft is visible only to `event.manage`.
  bool isVisibleTo(String uid) => status != EventStatus.draft || canManage(uid);

  bool get isJoinable =>
      status == EventStatus.published || status == EventStatus.live;

  /// Settlements, expenses and chat stay open until an event is archived.
  bool get allowsChatAndMoney => status != EventStatus.archived;

  /// Once an event ends, only `event.manage` can change its tasks.
  bool canEditTasks(String uid) => switch (status) {
    EventStatus.archived => false,
    EventStatus.ended => canManage(uid),
    _ => true,
  };

  /// How sessions decide who attends (Req 50), from
  /// `settings.attendancePolicy`. Missing means everyone.
  AttendancePolicy get attendancePolicy =>
      AttendancePolicy.of(settings['attendancePolicy']);

  /// Adding and editing sessions (Req 48) needs `schedule.edit` and the
  /// schedule module. Once ended only `event.manage` may, and once archived
  /// nobody, as with tasks.
  bool canEditSchedule(String uid) =>
      isModuleOn('schedule') && can(uid, 'schedule.edit') && canEditTasks(uid);

  /// Nobody but organizers may see a draft, so an event with plain members
  /// cannot go back to one.
  bool get canBeDraft =>
      memberIds.every((uid) => uid == creatorId || adminIds.contains(uid));

  /// The status an archived event returns to.
  EventStatus restoredStatus(DateTime now) => (endDate != null && isPast(now))
      ? EventStatus.ended
      : EventStatus.published;

  /// Whether [uid] holds the Owner role.
  bool isOwner(String uid) => rolesOf(uid).contains('owner');

  /// Whether [actor] may remove [target], matching `removeEventMember`:
  /// `members.manage` is needed, and `roles.manage` too when [target] also
  /// manages members. The owner cannot be removed. [targetCan] answers for
  /// [target], from their member document.
  bool canRemoveMember({
    required String actor,
    required String target,
    required bool Function(String permission) targetCan,
    required bool targetIsOwner,
  }) =>
      actor != target &&
      !targetIsOwner &&
      can(actor, 'members.manage') &&
      (!targetCan('members.manage') || can(actor, 'roles.manage'));

  /// Check if [uid] is a member (memberIds includes admins and owner).
  bool isMember(String uid) => memberIds.contains(uid);

  EventModel copyWith({
    String? title,
    String? description,
    String? titleGu,
    String? descriptionGu,
    DateTime? startDate,
    DateTime? endDate,
    EventStatus? status,
    String? currency,
    String? timeZone,
    List<EventVenue>? venues,
    List<String>? languages,
    Map<String, dynamic>? labels,
    Map<String, bool>? modules,
    bool? dateOnly,
    int? capacity,
    int? memberLimit,
    bool clearCapacity = false,
    bool clearMemberLimit = false,
    bool clearStartDate = false,
    bool clearEndDate = false,
  }) {
    return _copy(
      title: title,
      description: description,
      titleGu: titleGu,
      descriptionGu: descriptionGu,
      startDate: startDate,
      endDate: endDate,
      status: status,
      currency: currency,
      timeZone: timeZone,
      venues: venues,
      languages: languages,
      labels: labels,
      modules: modules,
      dateOnly: dateOnly,
      capacity: capacity,
      memberLimit: memberLimit,
      clearCapacity: clearCapacity,
      clearMemberLimit: clearMemberLimit,
      clearStartDate: clearStartDate,
      clearEndDate: clearEndDate,
    );
  }

  EventModel _copy({
    String? title,
    String? description,
    String? titleGu,
    String? descriptionGu,
    DateTime? startDate,
    DateTime? endDate,
    EventStatus? status,
    String? currency,
    String? timeZone,
    List<EventVenue>? venues,
    List<String>? languages,
    Map<String, dynamic>? labels,
    Map<String, bool>? modules,
    bool? dateOnly,
    int? capacity,
    int? memberLimit,
    bool clearCapacity = false,
    bool clearMemberLimit = false,
    bool clearStartDate = false,
    bool clearEndDate = false,
    String? viewerId,
    List<String>? myRoleIds,
    Set<String>? myPermissions,
  }) {
    return EventModel(
      id: id,
      title: title ?? this.title,
      creatorId: creatorId,
      description: description ?? this.description,
      templateId: templateId,
      displayType: displayType,
      organizerId: organizerId,
      timeZone: timeZone ?? this.timeZone,
      venues: venues ?? this.venues,
      languages: languages ?? this.languages,
      modules: modules ?? this.modules,
      labels: labels ?? this.labels,
      settings: settings,
      capacity: clearCapacity ? null : (capacity ?? this.capacity),
      memberLimit: clearMemberLimit ? null : (memberLimit ?? this.memberLimit),
      memberCount: _memberCount,
      dateOnly: dateOnly ?? this.dateOnly,
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      adminIds: adminIds,
      memberIds: memberIds,
      status: status ?? this.status,
      currency: currency ?? this.currency,
      createdAt: createdAt,
      updatedAt: updatedAt,
      viewerId: viewerId ?? this.viewerId,
      myRoleIds: myRoleIds ?? this.myRoleIds,
      myPermissions: myPermissions ?? this.myPermissions,
      cover: cover,
      titleGu: titleGu ?? this.titleGu,
      descriptionGu: descriptionGu ?? this.descriptionGu,
    );
  }
}

const _everything = {
  'event.manage',
  'event.transfer',
  'members.manage',
  'roles.manage',
  'schedule.edit',
  'updates.send',
  'participants.read',
  'participants.edit',
  'participants.readPrivate',
  'participants.import',
  'group.readOwn',
  'group.editOwn',
  'registrations.manage',
  'money.read',
  'money.record',
  'money.refund',
  'money.dueAtDoor',
  'budget.read',
  'budget.edit',
  'expenses.readAll',
  'contributions.manage',
  'tasks.manage',
  'chat.send',
  'chat.urgent',
  'messages.send',
  'checkin.scan',
  'checkin.lookup',
  'counts.read',
  'photoConsent.read',
  'incidents.report',
  'incidents.receive',
  'reports.export',
  'competition.manage',
  'scores.enter',
};

final _adminPermissions = _everything.difference(const {
  'event.transfer',
  'roles.manage',
});
