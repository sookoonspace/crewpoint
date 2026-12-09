import 'package:flutter/foundation.dart';
import 'package:crewpoint_app/app/core/labels/label_resolver.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/registration/domain/waivers.dart';

/// A person's newest invite to become a linked adult (#251): how it was
/// sent, to whom, and until when it works.
@immutable
class PersonInvite {
  const PersonInvite({
    required this.method,
    required this.sentTo,
    this.expiresAt,
    this.expired = false,
  });

  static PersonInvite? tryParse(Object? raw) {
    if (raw is! Map || raw['method'] is! String) return null;
    final at = raw['expiresAt'];
    return PersonInvite(
      method: raw['method'] as String,
      sentTo: raw['sentTo'] as String? ?? '',
      expiresAt: at is num
          ? DateTime.fromMillisecondsSinceEpoch(at.toInt(), isUtc: true)
          : null,
      expired: raw['expired'] == true,
    );
  }

  /// `email` or `phone`.
  final String method;

  /// The email, or the phone in E.164.
  final String sentTo;
  final DateTime? expiresAt;
  final bool expired;

  bool get byPhone => method == 'phone';
}

/// An adult linked to the group (#251), the contact among them.
@immutable
class LinkedAdult {
  const LinkedAdult({
    required this.uid,
    required this.name,
    this.contact = false,
    this.you = false,
  });

  static LinkedAdult? tryParse(Object? raw) {
    if (raw is! Map || raw['uid'] is! String) return null;
    return LinkedAdult(
      uid: raw['uid'] as String,
      name: raw['name'] as String? ?? '',
      contact: raw['contact'] == true,
      you: raw['you'] == true,
    );
  }

  final String uid;
  final String name;
  final bool contact;
  final bool you;
}

/// One person in "my registration": their name and category, the
/// waivers they still need to accept (#246), and whether they have an
/// account linked or may be invited to link one (#251).
@immutable
class MyPerson {
  const MyPerson({
    required this.name,
    this.id = '',
    this.categoryId,
    this.isChild = false,
    this.missingWaivers = const [],
    this.linked = false,
    this.invitable = false,
    this.invite,
  });

  final String id;
  final String name;
  final String? categoryId;
  final bool isChild;
  final List<String> missingWaivers;

  /// Whether an account is linked to this person.
  final bool linked;

  /// An adult with no account yet, who may be invited.
  final bool invitable;

  /// Their newest invite still waiting, or null.
  final PersonInvite? invite;
}

/// What `inviteGroupAdult` sent (#251): the link to share by phone.
@immutable
class GroupInviteSent {
  const GroupInviteSent({
    required this.link,
    required this.method,
    this.expiresAt,
  });

  factory GroupInviteSent.fromMap(Map<String, Object?> data) {
    final at = data['expiresAt'];
    return GroupInviteSent(
      link: data['link'] as String? ?? '',
      method: data['method'] as String? ?? 'email',
      expiresAt: at is num
          ? DateTime.fromMillisecondsSinceEpoch(at.toInt(), isUtc: true)
          : null,
    );
  }

  final String link;
  final String method;
  final DateTime? expiresAt;
}

/// The caller's registration, from `getMyRegistration` (#242).
@immutable
class MyRegistration {
  const MyRegistration({
    required this.status,
    this.waitlistPosition,
    this.submittedAt,
    this.groupName = '',
    this.people = const [],
    this.offerExpiresAt,
    this.isContact = true,
    this.adults = const [],
  });

  final String status;
  final int? waitlistPosition;
  final DateTime? submittedAt;
  final String groupName;
  final List<MyPerson> people;

  /// When a waitlist offer for the group runs out (#248); null without one.
  final DateTime? offerExpiresAt;

  /// Whether the caller is the registration's contact (#251); only the
  /// contact removes linked adults or hands the role over.
  final bool isContact;

  /// The adults linked to the group, the contact among them (#251).
  final List<LinkedAdult> adults;

  /// Whether a place is on offer at [now].
  bool offeredAt(DateTime now) =>
      status == 'waitlisted' &&
      offerExpiresAt != null &&
      now.isBefore(offerExpiresAt!);
}

/// "My registration" for an event (Spec #233 Req 9, 19, 35; #242): the
/// event's name and dates, the caller's registration if they have one, and
/// the after-registration note, which the server sends only to submitted
/// groups and replaces from its date.
@immutable
class MyRegistrationView {
  const MyRegistrationView({
    required this.title,
    required this.timeZone,
    this.titleGu,
    this.startDate,
    this.endDate,
    this.dateOnly = false,
    this.deadline,
    this.labels = const {},
    this.registration,
    this.note,
    this.waivers = const [],
    this.money,
  });

  factory MyRegistrationView.fromMap(Map<String, Object?> data) {
    DateTime? time(Object? raw) => raw is num
        ? DateTime.fromMillisecondsSinceEpoch(raw.toInt(), isUtc: true)
        : null;
    final r = data['registration'];
    return MyRegistrationView(
      title: data['title'] as String? ?? '',
      titleGu: gujaratiOf(data['gu'], 'title'),
      timeZone: data['timeZone'] as String? ?? 'UTC',
      startDate: time(data['startDate']),
      endDate: time(data['endDate']),
      dateOnly: data['dateOnly'] == true,
      deadline: time(data['deadline']),
      labels: data['labels'] is Map
          ? Map<String, dynamic>.from(data['labels'] as Map)
          : const {},
      registration: r is Map && r['status'] is String
          ? MyRegistration(
              status: r['status'] as String,
              waitlistPosition: (r['waitlistPosition'] as num?)?.toInt(),
              submittedAt: time(r['submittedAt']),
              groupName: r['groupName'] as String? ?? '',
              offerExpiresAt: time(r['offerExpiresAt']),
              isContact: r['isContact'] != false,
              adults: [
                for (final a in (r['adults'] as List?) ?? const [])
                  ?LinkedAdult.tryParse(a),
              ],
              people: [
                for (final p in (r['people'] as List?) ?? const [])
                  if (p is Map && p['name'] is String)
                    MyPerson(
                      id: p['id'] as String? ?? '',
                      name: p['name'] as String,
                      categoryId: p['categoryId'] as String?,
                      isChild: p['isChild'] == true,
                      missingWaivers: [
                        for (final w
                            in (p['missingWaivers'] as List?) ?? const [])
                          if (w is String) w,
                      ],
                      linked: p['linked'] == true,
                      invitable: p['invitable'] == true,
                      invite: PersonInvite.tryParse(p['invite']),
                    ),
              ],
            )
          : null,
      note: LocalText.tryParse(data['note']),
      waivers: [
        for (final raw in (data['waivers'] as List?) ?? const [])
          ?Waiver.tryParse(raw),
      ],
      money: MyMoney.tryParse(data['money']),
    );
  }

  final String title;

  /// The name in Gujarati, where the organizer gave one (#254).
  final String? titleGu;
  final String timeZone;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool dateOnly;
  final DateTime? deadline;
  final Map<String, dynamic> labels;
  final MyRegistration? registration;

  /// The name in [language] (`context.languageCode`).
  String titleIn(String language) => textIn(language, title, titleGu);
  final LocalText? note;

  /// The event's waivers (#246), to accept the missing ones here.
  final List<Waiver> waivers;

  /// The family's own money (Spec #321 Req 45; #328), null without a fee.
  final MyMoney? money;

  LabelResolver get words => LabelResolver(labels);

  /// The event's words in [language], for translated screens
  /// (`context.languageCode`; Spec #233 Req 58).
  LabelResolver wordsIn(String language) =>
      LabelResolver(labels, language: language);
}

/// A registration of mine that is not confirmed yet, for home (#292):
/// waitlisted or pending, so I am not a member of its event yet.
@immutable
class WaitingRegistration {
  const WaitingRegistration({
    required this.eventId,
    required this.slug,
    required this.title,
    required this.status,
    this.startDate,
    this.endDate,
    this.dateOnly = false,
    this.timeZone = 'UTC',
    this.waitlistPosition,
    this.offerExpiresAt,
  });

  static WaitingRegistration? tryParse(Object? raw) {
    if (raw is! Map || raw['eventId'] is! String || raw['slug'] is! String) {
      return null;
    }
    DateTime? time(Object? v) => v is num
        ? DateTime.fromMillisecondsSinceEpoch(v.toInt(), isUtc: true)
        : null;
    return WaitingRegistration(
      eventId: raw['eventId'] as String,
      slug: raw['slug'] as String,
      title: raw['title'] as String? ?? '',
      status: raw['status'] as String? ?? 'waitlisted',
      startDate: time(raw['startDate']),
      endDate: time(raw['endDate']),
      dateOnly: raw['dateOnly'] == true,
      timeZone: raw['timeZone'] as String? ?? 'UTC',
      waitlistPosition: (raw['waitlistPosition'] as num?)?.toInt(),
      offerExpiresAt: time(raw['offerExpiresAt']),
    );
  }

  final String eventId;
  final String slug;
  final String title;

  /// `waitlisted` or `pending`.
  final String status;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool dateOnly;
  final String timeZone;
  final int? waitlistPosition;
  final DateTime? offerExpiresAt;

  bool offeredAt(DateTime now) =>
      status == 'waitlisted' &&
      offerExpiresAt != null &&
      now.isBefore(offerExpiresAt!);

  /// Whether the event is over at [now], so home leaves it out.
  bool isPastAt(DateTime now) {
    final end = endDate ?? startDate;
    return end != null && end.add(const Duration(days: 1)).isBefore(now);
  }
}
