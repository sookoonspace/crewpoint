import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:crewpoint_app/app/features/dashboard/data/member_calls.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/expense_access.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/invite.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/role.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/money/domain/group_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_account.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category_preview.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';
import 'package:crewpoint_app/app/features/money/domain/pricing.dart';
import 'package:crewpoint_app/app/features/registration/domain/public_event.dart';
import 'package:crewpoint_app/app/features/registration/domain/my_registration.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_form.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart';
import 'package:crewpoint_app/app/features/registration/domain/committee.dart';
import 'package:crewpoint_app/app/features/registration/domain/duplicates.dart';
import 'package:crewpoint_app/app/features/registration/domain/waitlist.dart';
import 'package:crewpoint_app/app/features/registration/domain/waivers.dart';

/// Stands in for the member and role callables. With a [firestore], it writes
/// what the server would: member documents with their permissions worked out
/// from roles, role documents, and the arrays. Server-side checks are covered
/// by `functions/test/events/roles.test.ts`, `inviteRoles.test.ts` and
/// `inviteLinks.test.ts`.
class FakeMemberCalls implements MemberCalls {
  FakeMemberCalls({this.firestore, this.code = 'ABC234'});

  final FirebaseFirestore? firestore;
  final String code;

  /// Every call, as `name:arguments`, for tests to check.
  final calls = <String>[];

  /// Thrown by the next call, then cleared, to test failures.
  Object? failNext;

  /// What [linkMyParticipants] answers.
  LinkResult linkResult = (
    linked: const <String>[],
    asked: const <String>[],
    unverified: false,
  );

  /// What [recalculateCounts] writes to `stats/current`, as the server
  /// would, with `updatedAt` set to now.
  Map<String, Object?> counts = const {};

  /// What [exportRoster] answers.
  String rosterCsv = 'Name\r\n';

  void _maybeFail() {
    final error = failNext;
    if (error != null) {
      failNext = null;
      throw error;
    }
  }

  DocumentReference<Map<String, dynamic>> _event(String eventId) =>
      firestore!.collection('events').doc(eventId);

  Future<List<RoleDefinition>> _roles(String eventId) async {
    final snap = await _event(eventId).collection('roles').get();
    return resolveRoles(RoleCatalogue.current, {
      for (final doc in snap.docs) doc.id: doc.data(),
    });
  }

  /// Rewrites [uid]'s member document, then touches the event so its
  /// listeners, and so `fakeMemberships`, see the change.
  Future<void> _writeMember(
    String eventId,
    String uid,
    List<String> roleIds,
  ) async {
    final roles = await _roles(eventId);
    final event = await _event(eventId).get();
    final access = ExpenseAccess.fromMap(
      (event.data()?['settings'] as Map?)?['expenseAccess'],
    );
    await _event(eventId).collection('members').doc(uid).set({
      'uid': uid,
      'roleIds': roleIds,
      'permissions': computePermissions(
        roleIds,
        roles,
        readsAllExpenses: access.readsAll(uid, roleIds),
      ),
    }, SetOptions(merge: true));
    final adminLevel = roleIds.any(
      (r) => r == 'owner' || r == 'coOwner' || r == 'admin',
    );
    await _event(eventId).update({
      'adminIds': adminLevel
          ? FieldValue.arrayUnion([uid])
          : FieldValue.arrayRemove([uid]),
      'updatedAt': DateTime.now(),
    });
  }

  /// Saves the setting, logs the change, and recalculates every member, as
  /// `setExpenseAccess` does.
  @override
  Future<void> saveGroup({
    required String eventId,
    required String groupId,
    required String name,
  }) async {
    calls.add('saveGroup:$groupId:$name');
    _maybeFail();
    if (firestore == null) return;
    final ref = _event(eventId).collection('groups').doc(groupId);
    final existing = await ref.get();
    await ref.set({
      'name': name.trim(),
      'sortName': name.trim().toLowerCase(),
      if (!existing.exists) 'adultUids': <String>[],
    }, SetOptions(merge: true));
  }

  /// Links the adults and copies the group onto their member documents, as
  /// `setGroupAdults` does.
  @override
  Future<void> setGroupAdults({
    required String eventId,
    required String groupId,
    required List<String> uids,
  }) async {
    calls.add('setGroupAdults:$groupId:${uids.join(',')}');
    _maybeFail();
    if (firestore == null) return;
    final ref = _event(eventId).collection('groups').doc(groupId);
    final before = ((await ref.get()).data()?['adultUids'] as List? ?? [])
        .cast<String>();
    await ref.update({'adultUids': uids});
    for (final uid in {...before, ...uids}) {
      final member = _event(eventId).collection('members').doc(uid);
      final data = (await member.get()).data();
      if (data == null) continue;
      final ids = {...((data['groupIds'] as List?) ?? []).cast<String>()};
      uids.contains(uid) ? ids.add(groupId) : ids.remove(groupId);
      final perms = {...((data['permissions'] as List?) ?? []).cast<String>()};
      ids.isEmpty ? perms.remove('group.editOwn') : perms.add('group.editOwn');
      await member.update({
        'groupIds': ids.toList(),
        'permissions': [
          for (final p in RoleCatalogue.current.permissions)
            if (perms.contains(p)) p,
        ],
      });
    }
  }

  @override
  Future<void> deleteGroup({
    required String eventId,
    required String groupId,
  }) async {
    calls.add('deleteGroup:$groupId');
    _maybeFail();
    if (firestore == null) return;
    final people = await _event(eventId)
        .collection('participants')
        .where('groupId', isEqualTo: groupId)
        .limit(1)
        .get();
    if (people.docs.isNotEmpty) {
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Move or remove the people in this group first.',
      );
    }
    await setGroupAdults(eventId: eventId, groupId: groupId, uids: const []);
    await _event(eventId).collection('groups').doc(groupId).delete();
  }

  /// Marks the listed groups' people cancelled, as `cancelImportedGroups`
  /// does.
  @override
  Future<void> cancelImportedGroups({
    required String eventId,
    required String jobId,
    required List<String> groupIds,
  }) async {
    calls.add('cancelImportedGroups:$jobId:${groupIds.join(',')}');
    _maybeFail();
    if (firestore == null) return;
    for (final g in groupIds) {
      await _event(
        eventId,
      ).collection('groups').doc(g).update({'status': 'cancelled'});
      final people = await _event(
        eventId,
      ).collection('participants').where('groupId', isEqualTo: g).get();
      for (final p in people.docs) {
        await p.reference.update({'status': 'cancelled'});
      }
    }
    await _event(eventId).collection('imports').doc(jobId).update({
      'cancelledGroupIds': FieldValue.arrayUnion(groupIds),
    });
  }

  @override
  Future<void> setExpenseAccess({
    required String eventId,
    required ExpenseAccess access,
  }) async {
    calls.add('setExpenseAccess:${access.mode.name}');
    _maybeFail();
    if (firestore == null) return;
    await _event(eventId).set({
      'settings': {'expenseAccess': access.toMap()},
    }, SetOptions(merge: true));
    final members = await _event(eventId).collection('members').get();
    for (final doc in members.docs) {
      final roleIds = (doc.data()['roleIds'] as List).cast<String>();
      await _writeMember(eventId, doc.id, roleIds);
    }
  }

  @override
  Future<void> setMemberRoles({
    required String eventId,
    required String uid,
    required List<String> roleIds,
  }) async {
    calls.add('setMemberRoles:$uid:${roleIds.join(',')}');
    _maybeFail();
    if (firestore != null) await _writeMember(eventId, uid, roleIds);
  }

  Future<void> _recalculateHolders(String eventId, String roleId) async {
    final holders = await _event(
      eventId,
    ).collection('members').where('roleIds', arrayContains: roleId).get();
    for (final doc in holders.docs) {
      final roleIds = (doc.data()['roleIds'] as List).cast<String>();
      await _writeMember(eventId, doc.id, roleIds);
    }
  }

  @override
  Future<void> saveEventRole({
    required String eventId,
    required String roleId,
    required String name,
    required List<String> permissions,
  }) async {
    calls.add('saveEventRole:$roleId:$name:${permissions.join(',')}');
    _maybeFail();
    if (firestore == null) return;
    await _event(eventId).collection('roles').doc(roleId).set({
      'name': name,
      'permissions': permissions,
      'preset': RoleCatalogue.current.presets.any((p) => p.id == roleId),
    });
    await _recalculateHolders(eventId, roleId);
  }

  @override
  Future<void> deleteEventRole({
    required String eventId,
    required String roleId,
  }) async {
    calls.add('deleteEventRole:$roleId');
    _maybeFail();
    if (firestore == null) return;
    final isPreset = RoleCatalogue.current.presets.any((p) => p.id == roleId);
    final held = await _event(
      eventId,
    ).collection('members').where('roleIds', arrayContains: roleId).get();
    if (!isPreset && held.docs.isNotEmpty) {
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Take this role off everyone who holds it first.',
      );
    }
    await _event(eventId).collection('roles').doc(roleId).delete();
    await _recalculateHolders(eventId, roleId);
  }

  /// The event's invite links, newest first, as `listInviteLinks` keeps
  /// them. The first one made has [code]; later ones end in their number.
  final inviteLinks = <InviteLink>[];

  /// The expiry a link made without one gets, standing in for the server's
  /// template default.
  DateTime inviteExpiresAt = DateTime(2027, 7, 16);

  @override
  Future<List<InviteLink>> listInviteLinks(String eventId) async {
    calls.add('listInviteLinks');
    _maybeFail();
    return List.of(inviteLinks);
  }

  @override
  Future<InviteLink> createInviteLink({
    required String eventId,
    required String roleId,
    DateTime? expiresAt,
    bool singleUse = false,
  }) async {
    calls.add(
      'createInviteLink:$roleId:$singleUse'
      '${expiresAt == null ? '' : ':${expiresAt.toIso8601String()}'}',
    );
    _maybeFail();
    final n = inviteLinks.length;
    final link = InviteLink(
      code: n == 0 ? code : '${code.substring(0, 5)}$n',
      roleId: roleId,
      expiresAt: expiresAt ?? inviteExpiresAt,
      singleUse: singleUse,
      createdAt: DateTime.now(),
    );
    inviteLinks.insert(0, link);
    return link;
  }

  InviteLink _replaceLink(String code, InviteLink Function(InviteLink) change) {
    final i = inviteLinks.indexWhere((l) => l.code == code);
    if (i < 0) {
      throw FirebaseFunctionsException(code: 'not-found', message: 'No link');
    }
    return inviteLinks[i] = change(inviteLinks[i]);
  }

  @override
  Future<InviteLink> setInviteLinkExpiry({
    required String eventId,
    required String code,
    required DateTime expiresAt,
  }) async {
    calls.add('setInviteLinkExpiry:$code:${expiresAt.toIso8601String()}');
    _maybeFail();
    return _replaceLink(
      code,
      (l) => InviteLink(
        code: l.code,
        roleId: l.roleId,
        expiresAt: expiresAt,
        singleUse: l.singleUse,
        uses: l.uses,
        usedAt: l.usedAt,
        createdAt: l.createdAt,
      ),
    );
  }

  @override
  Future<InviteLink> turnOffInviteLink({
    required String eventId,
    required String code,
  }) async {
    calls.add('turnOffInviteLink:$code');
    _maybeFail();
    return _replaceLink(
      code,
      (l) => InviteLink(
        code: l.code,
        roleId: l.roleId,
        expiresAt: l.expiresAt,
        singleUse: l.singleUse,
        uses: l.uses,
        usedAt: l.usedAt,
        createdAt: l.createdAt,
        turnedOffAt: DateTime.now(),
      ),
    );
  }

  /// What [previewInvite] answers, by code. Any other code is not found.
  final previews = <String, InvitePreview>{};

  @override
  Future<InvitePreview> previewInvite(String code) async {
    calls.add('previewInvite:$code');
    _maybeFail();
    final preview = previews[code.toUpperCase()];
    if (preview == null) {
      throw FirebaseFunctionsException(
        code: 'not-found',
        message: 'This code is invalid or has expired.',
      );
    }
    return preview;
  }

  /// Joins as `joinEvent` would, answering with the previewed event.
  @override
  Future<String> joinEvent(String code) async {
    calls.add('joinEvent:$code');
    _maybeFail();
    final preview = previews[code.toUpperCase()];
    if (preview == null) {
      throw FirebaseFunctionsException(
        code: 'not-found',
        message: 'This code is invalid or has expired.',
      );
    }
    return preview.eventId;
  }

  @override
  Future<void> removeMember({
    required String eventId,
    required String uid,
  }) async {
    calls.add('removeMember:$uid');
    _maybeFail();
    if (firestore == null) return;
    await _event(eventId).collection('members').doc(uid).delete();
    await _event(eventId).update({
      'memberIds': FieldValue.arrayRemove([uid]),
      'adminIds': FieldValue.arrayRemove([uid]),
    });
  }

  @override
  Future<void> saveCrew({
    required String eventId,
    required String crewId,
    required String name,
  }) async {
    calls.add('saveCrew:$crewId:$name');
    _maybeFail();
    if (firestore == null) return;
    await _event(eventId).collection('crews').doc(crewId).set({
      'name': name.trim(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> setCrewMembers({
    required String eventId,
    required String crewId,
    required List<String> uids,
  }) async {
    calls.add('setCrewMembers:$crewId:${uids.join(',')}');
    _maybeFail();
    if (firestore == null) return;
    final members = await _event(eventId).collection('members').get();
    for (final doc in members.docs) {
      final crews = ((doc.data()['crewIds'] as List?) ?? const [])
          .cast<String>()
          .toSet();
      final next = uids.contains(doc.id)
          ? ({...crews, crewId})
          : ({...crews}..remove(crewId));
      if (next.length != crews.length) {
        await doc.reference.update({'crewIds': next.toList()});
      }
    }
  }

  @override
  Future<void> deleteCrew({
    required String eventId,
    required String crewId,
  }) async {
    calls.add('deleteCrew:$crewId');
    _maybeFail();
    if (firestore == null) return;
    await _event(eventId).collection('crews').doc(crewId).delete();
    await setCrewMembers(eventId: eventId, crewId: crewId, uids: const []);
    calls.removeLast();
    final tasks = await _event(
      eventId,
    ).collection('tasks').where('crewId', isEqualTo: crewId).get();
    for (final doc in tasks.docs) {
      await doc.reference.update({'crewId': null});
    }
  }

  DocumentReference<Map<String, dynamic>> _offer(String eventId) =>
      _event(eventId).collection('ownership').doc('offer');

  /// The signed-in person, for ownership calls. Tests set it to act as
  /// someone else on another device.
  String actingAs = 'owner';

  @override
  Future<void> offerOwnership({
    required String eventId,
    required String toUid,
  }) async {
    calls.add('offerOwnership:$toUid');
    _maybeFail();
    if (firestore == null) return;
    await _offer(eventId).set({'from': actingAs, 'to': toUid});
  }

  @override
  Future<void> acceptOwnership({required String eventId}) async {
    calls.add('acceptOwnership');
    _maybeFail();
    if (firestore == null) return;
    final offer = (await _offer(eventId).get()).data()!;
    final from = offer['from'] as String;
    final to = offer['to'] as String;
    Future<List<String>> rolesOf(String uid) async =>
        (((await _event(
                      eventId,
                    ).collection('members').doc(uid).get()).data()?['roleIds']
                    as List?) ??
                const [])
            .cast<String>();
    final toRoles = await rolesOf(to);
    final fromRoles = await rolesOf(from);
    await _offer(eventId).delete();
    await _event(eventId).update({'creatorId': to});
    await _writeMember(eventId, from, [
      for (final r in fromRoles)
        if (r != 'owner' && r != 'coOwner') r,
      'coOwner',
    ]);
    await _writeMember(eventId, to, [
      for (final r in toRoles)
        if (!const {'owner', 'coOwner', 'admin', 'participant'}.contains(r)) r,
      'owner',
    ]);
  }

  @override
  Future<void> cancelOwnershipOffer({required String eventId}) async {
    calls.add('cancelOwnershipOffer');
    _maybeFail();
    if (firestore == null) return;
    await _offer(eventId).delete();
  }

  @override
  Future<LinkResult> linkMyParticipants() async {
    calls.add('linkMyParticipants');
    _maybeFail();
    return linkResult;
  }

  /// Settles a link request as `resolveLinkRequest` does: links the record
  /// or the group, or marks it not a match.
  @override
  Future<void> resolveLinkRequest({
    required String eventId,
    required String uid,
    String? participantId,
    String? groupId,
    bool dismiss = false,
  }) async {
    calls.add(
      'resolveLinkRequest:$uid:${participantId ?? groupId ?? 'dismiss'}',
    );
    _maybeFail();
    if (firestore == null) return;
    final request = _event(eventId).collection('linkRequests').doc(uid);
    if (dismiss) {
      await request.update({'status': 'dismissed'});
      return;
    }
    if (participantId != null) {
      await _event(
        eventId,
      ).collection('participants').doc(participantId).update({'uid': uid});
    }
    if (groupId != null) {
      await _event(eventId).collection('groups').doc(groupId).update({
        'adultUids': FieldValue.arrayUnion([uid]),
      });
    }
    await request.delete();
  }

  @override
  Future<void> recalculateCounts(String eventId) async {
    calls.add('recalculateCounts:$eventId');
    _maybeFail();
    await firestore?.doc('events/$eventId/stats/current').set({
      ...counts,
      'updatedAt': Timestamp.now(),
    });
  }

  @override
  Future<String> exportRoster(
    String eventId, {
    bool includePrivate = false,
  }) async {
    calls.add('exportRoster:$eventId:$includePrivate');
    _maybeFail();
    return rosterCsv;
  }

  /// Keeps the current counts as a freeze, as `freezeCounts` does.
  @override
  Future<void> freezeCounts(String eventId, {String? label}) async {
    calls.add('freezeCounts:$eventId:${label ?? ''}');
    _maybeFail();
    final db = firestore;
    if (db == null) return;
    final current =
        (await db.doc('events/$eventId/stats/current').get()).data() ?? {};
    await db.collection('events/$eventId/countFreezes').add({
      'event': current['event'] ?? const <String, Object?>{},
      'sessions': current['sessions'] ?? const <String, Object?>{},
      'frozenAt': Timestamp.now(),
      'frozenBy': actingAs,
      'label': label,
    });
  }

  /// Saves a template as `saveAsTemplate` does, with only its name.
  @override
  Future<void> saveAsTemplate(String eventId, String name) async {
    calls.add('saveAsTemplate:$eventId:$name');
    _maybeFail();
    await firestore?.collection('users/$actingAs/templates').add({
      'version': 1,
      'name': {'en': name},
      'description': {'en': ''},
      'icon': 'add',
      'fastPath': false,
      'createdAt': Timestamp.now(),
    });
  }

  /// Public event pages by slug (#240); any other slug is not found.
  final Map<String, PublicEvent> eventPages = {};

  @override
  Future<PublicEvent> getEventPage(String slug) async {
    calls.add('getEventPage:$slug');
    _maybeFail();
    final page = eventPages[slug.toLowerCase()];
    if (page == null) {
      throw FirebaseFunctionsException(
        code: 'not-found',
        message: "We couldn't find this event.",
      );
    }
    return page;
  }

  /// Registration forms by slug (#242); any other slug is not found.
  final Map<String, RegistrationFormSpec> registrationForms = {};

  /// What the next new submission decides; `submitted` unless set.
  SubmitResult? nextSubmitResult;

  /// Every new submission's payload, in order; repeats are not added.
  final List<Map<String, Object?>> submissions = [];
  final Map<String, SubmitResult> _submitted = {};

  /// Refusals for a slug's form, as the server gives them (#244).
  final Map<String, FirebaseFunctionsException> registrationFormRefusals = {};

  /// Forms for "complete your registration" links, by registration ID
  /// (#249), and the links sent, as `groupId:email`.
  final completionForms = <String, RegistrationFormSpec>{};
  final completionLinks = <String>[];

  @override
  Future<void> sendCompletionLink({
    required String eventId,
    required String groupId,
    required String email,
  }) async {
    calls.add('sendCompletionLink:$groupId');
    _maybeFail();
    completionLinks.add('$groupId:$email');
  }

  @override
  Future<RegistrationFormSpec> getRegistrationForm(
    String slug, {
    String? complete,
  }) async {
    calls.add('getRegistrationForm:$slug');
    _maybeFail();
    if (complete != null) {
      final completing = completionForms[complete];
      if (completing == null) {
        throw FirebaseFunctionsException(
          code: 'permission-denied',
          message:
              'Please sign in with the email address this link was sent to.',
          details: const {'reason': 'completionEmail'},
        );
      }
      return completing;
    }
    final refusal = registrationFormRefusals[slug.toLowerCase()];
    if (refusal != null) throw refusal;
    final form = registrationForms[slug.toLowerCase()];
    if (form == null) {
      throw FirebaseFunctionsException(
        code: 'not-found',
        message: "We couldn't find this event.",
      );
    }
    return form;
  }

  /// "My registration" by slug (#242); any other slug is not found.
  final Map<String, MyRegistrationView> myRegistrations = {};

  @override
  Future<MyRegistrationView> getMyRegistration(String slug) async {
    calls.add('getMyRegistration:$slug');
    _maybeFail();
    final view = myRegistrations[slug.toLowerCase()];
    if (view == null) {
      throw FirebaseFunctionsException(
        code: 'not-found',
        message: "We couldn't find this event.",
      );
    }
    return view;
  }

  /// Server drafts by slug (#243), as `saveRegistrationDraft` keeps them:
  /// an older copy never replaces a newer one.
  final Map<String, ({Map<String, Object?> draft, DateTime savedAt})>
  savedDrafts = {};

  @override
  Future<DateTime> saveRegistrationDraft({
    required String slug,
    required Map<String, Object?> draft,
    required DateTime savedAt,
  }) async {
    calls.add('saveRegistrationDraft:$slug');
    _maybeFail();
    final kept = savedDrafts[slug];
    if (kept != null && kept.savedAt.isAfter(savedAt)) return kept.savedAt;
    savedDrafts[slug] = (draft: draft, savedAt: savedAt);
    return savedAt;
  }

  /// Every saved edit's payload, in order (#244).
  final List<Map<String, Object?>> updates = [];

  /// People a registration may grow to; more are refused as the server
  /// does, with its message. Null for no limit.
  int? roomFor;

  @override
  Future<int> updateRegistration(Map<String, Object?> payload) async {
    calls.add('updateRegistration');
    _maybeFail();
    final people = (payload['people'] as List?)?.length ?? 0;
    if (roomFor != null && people > roomFor!) {
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message:
            "There's no room to add more people. Please contact the organizer.",
        details: const {'reason': 'noRoom'},
      );
    }
    updates.add(payload);
    return 1;
  }

  /// Answers as `submitRegistration` does: a repeat with the same
  /// `submissionId` returns the first result and adds nothing.
  /// What `quoteFee` answers (Spec #321 Req 13): a fee in the server's
  /// shape, or null for an event without prices.
  Map<String, Object?>? quote;

  /// Payloads sent to `quoteFee`.
  final List<Map<String, Object?>> quotes = [];

  @override
  Future<Fee?> quoteFee(Map<String, Object?> payload) async {
    quotes.add(payload);
    _maybeFail();
    return feeFromMap(quote)?.fee;
  }

  @override
  Future<SubmitResult> submitRegistration(Map<String, Object?> payload) async {
    final id = payload['submissionId'] as String;
    calls.add('submitRegistration:$id');
    _maybeFail();
    final first = _submitted[id];
    if (first != null) return first;
    submissions.add(payload);
    final result =
        nextSubmitResult ??
        SubmitResult(registrationId: 'reg-$id', status: 'submitted');
    return _submitted[id] = result;
  }

  /// Link names other events hold, refused as the server does.
  final Set<String> takenSlugs = {};

  /// Whether the event's Stripe account is Ready, for the
  /// `stripeNotReady` refusal (#325) and what onboarding answers (#329).
  bool stripeReady = false;

  /// Settings sent to `saveMoneySettings`, newest last.
  final List<MoneySettings> savedMoneySettings = [];

  /// Saves as `saveMoneySettings` does, refusing "Payment needed to
  /// confirm" without a Ready Stripe account.
  @override
  Future<void> saveMoneySettings({
    required String eventId,
    required MoneySettings settings,
  }) async {
    calls.add('saveMoneySettings:$eventId');
    _maybeFail();
    if (settings.paymentToConfirm && !stripeReady) {
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Payment needed to confirm needs a Ready Stripe account.',
        details: const {'reason': 'stripeNotReady'},
      );
    }
    savedMoneySettings.add(settings);
    if (firestore == null) return;
    await _event(eventId).update({'settings.money': FieldValue.delete()});
    await _event(eventId).update({'settings.money': settings.toMap()});
  }

  /// Saves as `saveRegistrationSettings` does, keeping the slug.
  @override
  Future<void> saveRegistrationSettings({
    required String eventId,
    required RegistrationSettings settings,
    required int? capacity,
  }) async {
    calls.add('saveRegistrationSettings:${settings.mode.name}:$capacity');
    _maybeFail();
    if (firestore == null) return;
    final event = await _event(eventId).get();
    final slug =
        ((event.data()?['settings'] as Map?)?['registration'] as Map?)?['slug'];
    // The whole map is replaced, so a cleared condition or text goes. The
    // fake merges a map written to a dotted path, so clear it first.
    await _event(
      eventId,
    ).update({'settings.registration': FieldValue.delete()});
    await _event(eventId).update({
      'settings.registration': {...settings.toCallMap(), 'slug': slug},
      'capacity': capacity,
    });
  }

  @override
  Future<String?> claimEventSlug({
    required String eventId,
    String? slug,
  }) async {
    calls.add('claimEventSlug:$slug');
    _maybeFail();
    final kept = slug?.trim().toLowerCase();
    if (kept != null && takenSlugs.contains(kept)) {
      throw FirebaseFunctionsException(
        code: 'already-exists',
        message: 'Another event already uses this link. Try another.',
        details: const {'reason': 'taken'},
      );
    }
    await firestore?.doc('events/$eventId').update({
      'settings.registration.slug': kept,
    });
    return kept;
  }

  /// Waivers [saveWaiver] was sent, as the server keeps them: a changed
  /// title or text is a new version (#246).
  final savedWaivers = <Map<String, Object?>>[];

  @override
  Future<String> saveWaiver({
    required String eventId,
    String? waiverId,
    required LocalText title,
    required LocalText text,
    required WaiverAppliesTo appliesTo,
    required bool required,
    required bool requireLatest,
  }) async {
    calls.add('saveWaiver:${waiverId ?? 'new'}');
    _maybeFail();
    final ref = waiverId == null
        ? firestore?.collection('events/$eventId/waivers').doc()
        : firestore?.doc('events/$eventId/waivers/$waiverId');
    final before = (await ref?.get())?.data();
    final changed =
        before == null ||
        '${before['title']}' != '${title.toMap()}' ||
        '${before['text']}' != '${text.toMap()}';
    final version = before == null
        ? 1
        : ((before['version'] as num?)?.toInt() ?? 1) + (changed ? 1 : 0);
    final data = <String, Object?>{
      'title': title.toMap(),
      'text': text.toMap(),
      'version': version,
      'appliesTo': appliesTo.toMap(),
      'required': required,
      'requireLatest': requireLatest,
      if (before == null) 'createdAt': DateTime.now(),
    };
    savedWaivers.add({'id': ref?.id ?? waiverId ?? 'w', ...data});
    await ref?.set(data, SetOptions(merge: true));
    return ref?.id ?? waiverId ?? 'w';
  }

  /// What [acceptWaivers] was sent, as `participantId/waiverId`.
  final acceptedWaivers = <String>[];

  @override
  Future<int> acceptWaivers({
    required String slug,
    required List<({String participantId, String waiverId})> acceptances,
  }) async {
    calls.add('acceptWaivers:$slug');
    _maybeFail();
    acceptedWaivers.addAll([
      for (final a in acceptances) '${a.participantId}/${a.waiverId}',
    ]);
    return acceptances.length;
  }

  /// What [sendWaiverReminders] answers.
  int remindersSent = 0;

  @override
  Future<int> sendWaiverReminders(String eventId) async {
    calls.add('sendWaiverReminders:$eventId');
    _maybeFail();
    return remindersSent;
  }

  /// What [respondToOffer] answers: the reason it refuses with, or null to
  /// accept or decline as asked. Each answer is recorded in [offerAnswers].
  String? offerRefusal;
  final offerAnswers = <bool>[];

  @override
  Future<String> respondToOffer({
    required String slug,
    required bool accept,
  }) async {
    calls.add('respondToOffer:$slug:$accept');
    _maybeFail();
    if (offerRefusal case final reason?) {
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'This offer has expired.',
        details: {'reason': reason},
      );
    }
    offerAnswers.add(accept);
    return accept ? 'submitted' : 'cancelled';
  }

  /// Invites sent with [inviteGroupAdult] (#251), in order; each is
  /// `inv-N` with its link on the dev host.
  final adultInvites =
      <({String slug, String participantId, String? email, String? phone})>[];

  /// The reason [inviteGroupAdult], [removeGroupAdult] or
  /// [handOverContact] refuse with, or null to succeed.
  String? groupAdultRefusal;

  @override
  Future<GroupInviteSent> inviteGroupAdult({
    required String slug,
    required String participantId,
    String? email,
    String? phone,
  }) async {
    calls.add('inviteGroupAdult:$slug:$participantId');
    _maybeFail();
    _refuseGroupAdult();
    adultInvites.add((
      slug: slug,
      participantId: participantId,
      email: email,
      phone: phone,
    ));
    return GroupInviteSent(
      link:
          'https://crewpoint-dev.web.app/e/$slug/registration?invite=inv-${adultInvites.length}',
      method: email != null ? 'email' : 'phone',
      expiresAt: DateTime.utc(2027, 1, 1),
    );
  }

  /// Invites [acceptGroupInvite] knows, by ID, with the group's name, and
  /// the refusal reason for any other; [acceptedInvites] records accepts.
  final groupInvites = <String, String>{};
  String acceptRefusal = 'inviteNotFound';
  final acceptedInvites = <String>[];

  /// The view "my registration" shows once an invite is accepted, by
  /// invite ID, as the server would read it for the new linked adult.
  final viewAfterAccept = <String, MyRegistrationView>{};

  @override
  Future<String> acceptGroupInvite({
    required String slug,
    required String inviteId,
  }) async {
    calls.add('acceptGroupInvite:$slug:$inviteId');
    _maybeFail();
    final name = groupInvites[inviteId];
    if (name == null) {
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'This invite cannot be used.',
        details: {'reason': acceptRefusal},
      );
    }
    acceptedInvites.add(inviteId);
    if (viewAfterAccept[inviteId] case final view?) {
      myRegistrations[slug.toLowerCase()] = view;
    }
    return name;
  }

  /// Linked adults removed and contacts handed over (#251), as uids.
  final removedAdults = <String>[];
  final newContacts = <String>[];

  @override
  Future<void> removeGroupAdult({
    required String slug,
    required String uid,
  }) async {
    calls.add('removeGroupAdult:$slug:$uid');
    _maybeFail();
    _refuseGroupAdult();
    removedAdults.add(uid);
  }

  @override
  Future<void> handOverContact({
    required String slug,
    required String uid,
  }) async {
    calls.add('handOverContact:$slug:$uid');
    _maybeFail();
    _refuseGroupAdult();
    newContacts.add(uid);
  }

  void _refuseGroupAdult() {
    if (groupAdultRefusal case final reason?) {
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Refused.',
        details: {'reason': reason},
      );
    }
  }

  /// What [getWaitlist] answers, by event ID.
  final waitlists = <String, WaitlistView>{};

  @override
  Future<WaitlistView> getWaitlist(String eventId) async {
    calls.add('getWaitlist:$eventId');
    _maybeFail();
    return waitlists[eventId] ?? const WaitlistView();
  }

  /// What [manageOffer] was asked, as `action:registrationId[:hours]`; a
  /// registration in [noRoomFor] is refused with `noRoom`.
  final offerActions = <String>[];
  final noRoomFor = <String>{};

  @override
  Future<void> manageOffer({
    required String eventId,
    required String registrationId,
    required OfferAction action,
    int? hours,
  }) async {
    calls.add('manageOffer:${action.name}:$registrationId');
    _maybeFail();
    if (action == OfferAction.offer && noRoomFor.contains(registrationId)) {
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: "There's no room for this group.",
        details: const {'reason': 'noRoom'},
      );
    }
    offerActions.add(
      '${action.name}:$registrationId${hours == null ? '' : ':$hours'}',
    );
  }

  /// What [getMyWaitingRegistrations] answers (#292).
  List<WaitingRegistration> waitingRegistrations = const [];

  @override
  Future<List<WaitingRegistration>> getMyWaitingRegistrations() async {
    calls.add('getMyWaitingRegistrations');
    _maybeFail();
    return waitingRegistrations;
  }

  /// What [getRegistrationSummary] answers, by event ID (#249).
  final summaries = <String, RegistrationSummary>{};

  @override
  Future<RegistrationSummary> getRegistrationSummary(String eventId) async {
    calls.add('getRegistrationSummary:$eventId');
    _maybeFail();
    return summaries[eventId] ?? const RegistrationSummary();
  }

  /// Committee actions, as `action:registrationId[:confirmed]`; a
  /// registration in [overCapacityBy] is refused with `overCapacity` and
  /// that many over unless confirmed.
  final registrationActions = <String>[];
  final overCapacityBy = <String, int>{};

  @override
  Future<String> manageRegistration({
    required String eventId,
    required String registrationId,
    required RegistrationAction action,
    bool confirmOverCapacity = false,
  }) async {
    calls.add('manageRegistration:${action.name}:$registrationId');
    _maybeFail();
    final over = overCapacityBy[registrationId];
    if (over != null && !confirmOverCapacity) {
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'This takes the event $over over capacity.',
        details: {'reason': 'overCapacity', 'over': over},
      );
    }
    registrationActions.add(
      '${action.name}:$registrationId${confirmOverCapacity ? ':confirmed' : ''}',
    );
    return action == RegistrationAction.waitlist ? 'waitlisted' : 'submitted';
  }

  @override
  Future<void> cancelRegistrationById({
    required String slug,
    required String registrationId,
  }) async {
    calls.add('cancelRegistration:$registrationId');
    _maybeFail();
    registrationActions.add('cancel:$registrationId');
  }

  @override
  Future<void> resendConfirmation({
    required String eventId,
    required String registrationId,
  }) async {
    calls.add('resendConfirmation:$registrationId');
    _maybeFail();
    registrationActions.add('resend:$registrationId');
  }

  /// What [sendClosingReminder] answers.
  int closingRemindersSent = 0;

  @override
  Future<int> sendClosingReminder(String eventId) async {
    calls.add('sendClosingReminder:$eventId');
    _maybeFail();
    return closingRemindersSent;
  }

  /// What [getGroupRegistration] answers, by group ID.
  final groupRegistrations = <String, GroupRegistration>{};

  /// A group's money (#327), by group ID; the finance calls change it as
  /// the server would.
  final groupMoney = <String, GroupMoney>{};

  @override
  Future<GroupRegistrationView> getGroupRegistration({
    required String eventId,
    required String groupId,
  }) async {
    calls.add('getGroupRegistration:$groupId');
    _maybeFail();
    return GroupRegistrationView(
      registration: groupRegistrations[groupId],
      money: groupMoney[groupId],
    );
  }

  /// Every finance call (#327), newest last: `action`, `registrationId`
  /// and what was sent.
  final moneyActions = <Map<String, Object?>>[];

  /// A refusal reason the next finance call throws (`notPriced`,
  /// `wrongStatus`), then clears.
  String? moneyRefusal;
  final _moneyKeys = <String>{};

  /// Applies [change] to the money of [registrationId] once per [key], as
  /// `writeMoney` does, working the state out again.
  void _money(
    String action,
    String registrationId,
    String key,
    Map<String, Object?> sent,
    GroupMoney Function(GroupMoney) change,
  ) {
    calls.add('$action:$registrationId');
    _maybeFail();
    final refusal = moneyRefusal;
    if (refusal != null) {
      moneyRefusal = null;
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Refused.',
        details: {'reason': refusal},
      );
    }
    moneyActions.add({
      'action': action,
      'registrationId': registrationId,
      'idempotencyKey': key,
      ...sent,
    });
    if (!_moneyKeys.add(key)) return;
    final entry = groupMoney.entries
        .where((e) => e.value.registrationId == registrationId)
        .firstOrNull;
    if (entry == null) return;
    groupMoney[entry.key] = _withState(change(entry.value));
  }

  static GroupMoney _withState(GroupMoney m) {
    final state = moneyState(
      MoneyFigures(
        fee: m.total,
        noFee: m.noFee,
        paid: m.paid,
        refunded: m.refunded,
        pending: m.pending,
        donationPledged: m.donationPledged,
        donationReceived: m.donationReceived,
        // A refund request only exists once cancelled (#333).
        cancelled: m.refundRequest != null,
        refundRequest: switch (m.refundRequest) {
          null => RefundRequestState.none,
          final r when r.open => RefundRequestState.open,
          _ => RefundRequestState.closed,
        },
        refundRequested: m.refundRequest?.amount ?? 0,
      ),
    );
    return _copy(
      m,
      status: state.status,
      balanceDue: state.balanceDue,
      amountToPay: state.amountToPay,
      outstanding: state.outstanding,
      refundDue: state.refundDue,
    );
  }

  static GroupMoney _copy(
    GroupMoney m, {
    int? total,
    PaymentStatus? status,
    bool? noFee,
    int? paid,
    int? balanceDue,
    int? amountToPay,
    int? outstanding,
    int? refundDue,
    List<FeeAdjustmentView>? adjustments,
    List<MoneyHistoryEntry>? history,
    bool clearNewPrices = false,
    int? pending,
    int? donationReceived,
    List<PaymentReport>? reports,
    int? refunded,
    RefundRequest? refundRequest,
    int? cardRefundable,
  }) => GroupMoney(
    registrationId: m.registrationId,
    currency: m.currency,
    total: total ?? m.total,
    status: status ?? m.status,
    lines: m.lines,
    groupPrice: m.groupPrice,
    capApplied: m.capApplied,
    addOns: m.addOns,
    adjustments: adjustments ?? m.adjustments,
    noFee: noFee ?? m.noFee,
    paid: paid ?? m.paid,
    refunded: refunded ?? m.refunded,
    pending: pending ?? m.pending,
    donationPledged: m.donationPledged,
    donationReceived: donationReceived ?? m.donationReceived,
    balanceDue: balanceDue ?? m.balanceDue,
    amountToPay: amountToPay ?? m.amountToPay,
    outstanding: outstanding ?? m.outstanding,
    refundDue: refundDue ?? m.refundDue,
    history: history ?? m.history,
    atNewPrices: clearNewPrices ? null : m.atNewPrices,
    reports: reports ?? m.reports,
    refundRequest: refundRequest ?? m.refundRequest,
    cardRefundable: cardRefundable ?? m.cardRefundable,
  );

  @override
  Future<void> recordPayment({
    required String eventId,
    required String registrationId,
    required int amount,
    required String method,
    String? reference,
    required String idempotencyKey,
  }) async => _money(
    'recordPayment',
    registrationId,
    idempotencyKey,
    {'amount': amount, 'method': method, 'reference': reference},
    (m) => _copy(
      m,
      paid: m.paid + amount,
      history: [
        MoneyHistoryEntry(
          id: idempotencyKey,
          kind: MoneyEntryKind.payment,
          amount: amount,
          method: method,
          reference: reference,
          by: 'You',
          at: DateTime.utc(2027, 2, 10),
        ),
        ...m.history,
      ],
    ),
  );

  @override
  Future<void> adjustFee({
    required String eventId,
    required String registrationId,
    required int amount,
    required String reason,
    required String idempotencyKey,
  }) async => _money(
    'adjustFee',
    registrationId,
    idempotencyKey,
    {'amount': amount, 'reason': reason},
    (m) => _copy(
      m,
      total: m.noFee ? 0 : (m.total + amount).clamp(0, 1 << 31),
      adjustments: [
        ...m.adjustments,
        FeeAdjustmentView(amount: amount, reason: reason, by: 'You'),
      ],
    ),
  );

  @override
  Future<void> setNoFee({
    required String eventId,
    required String registrationId,
    required bool on,
    String? reason,
    required String idempotencyKey,
  }) async => _money(
    'setNoFee',
    registrationId,
    idempotencyKey,
    {'on': on, 'reason': reason},
    (m) => _copy(
      m,
      noFee: on,
      total: on ? 0 : m.priced + m.adjustments.fold(0, (s, a) => s + a.amount),
    ),
  );

  @override
  Future<int> applyNewPrices({
    required String eventId,
    required List<String> registrationIds,
    required String idempotencyKey,
  }) async {
    var changed = 0;
    for (final id in registrationIds) {
      final m = groupMoney.values
          .where((g) => g.registrationId == id)
          .firstOrNull;
      _money(
        'applyNewPrices',
        id,
        '$idempotencyKey:$id',
        const {},
        (m) => m.atNewPrices == null
            ? m
            : _copy(m, total: m.atNewPrices, clearNewPrices: true),
      );
      if (m?.atNewPrices != null) changed++;
    }
    return changed;
  }

  /// Every Stripe call (#329), newest last: `connect:eventId:country`
  /// (no country when continuing setup), `disconnect:eventId`.
  final stripeActions = <String>[];

  /// A `details.reason` the next Stripe call refuses with, then clears.
  String? stripeRefusal;

  void _stripeRefusal() {
    final refusal = stripeRefusal;
    if (refusal == null) return;
    stripeRefusal = null;
    throw FirebaseFunctionsException(
      code: 'failed-precondition',
      message: 'Refused.',
      details: {'reason': refusal},
    );
  }

  @override
  Future<StripeOnboarding> startStripeOnboarding(
    String eventId, {
    String? country,
  }) async {
    calls.add('startStripeOnboarding:$eventId');
    _maybeFail();
    _stripeRefusal();
    stripeActions.add(['connect', eventId, ?country].join(':'));
    final status = stripeReady ? StripeStatus.ready : StripeStatus.pending;
    await firestore?.doc('events/$eventId/moneyAccount/current').set({
      'accountId': 'acct_1',
      'status': status.name,
    });
    return (
      status: status,
      url: stripeReady ? null : 'https://connect.stripe.test/setup/acct_1',
    );
  }

  /// Card payment pages asked for (#330), newest last:
  /// `slug:amount|due:returnTo`.
  final checkouts = <String>[];

  /// A `details.reason` the next [startCheckout] refuses with, then clears.
  String? checkoutRefusal;

  @override
  Future<({String url, int amount})> startCheckout({
    required String slug,
    int? amount,
    required String returnTo,
  }) async {
    calls.add('startCheckout:$slug');
    _maybeFail();
    final refusal = checkoutRefusal;
    if (refusal != null) {
      checkoutRefusal = null;
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Refused.',
        details: {'reason': refusal},
      );
    }
    checkouts.add('$slug:${amount ?? 'due'}:$returnTo');
    final due = myRegistrations[slug.toLowerCase()]?.money?.amountToPay ?? 0;
    return (
      url: 'https://checkout.stripe.test/${checkouts.length}',
      amount: amount ?? due,
    );
  }

  /// Donations set (#331), newest last: `slug:amount` with `:help` when
  /// help with processing fees was ticked.
  final donations = <String>[];

  /// A `details.reason` the next [setDonation] refuses with, then clears.
  String? donationRefusal;

  /// My registration as the server would show it after [setDonation], by
  /// slug.
  final viewAfterDonation = <String, MyRegistrationView>{};

  @override
  Future<int> setDonation({
    required String slug,
    required int amount,
    bool processingHelp = false,
  }) async {
    calls.add('setDonation:$slug');
    _maybeFail();
    final refusal = donationRefusal;
    if (refusal != null) {
      donationRefusal = null;
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Refused.',
        details: {'reason': refusal},
      );
    }
    donations.add('$slug:$amount${processingHelp ? ':help' : ''}');
    final key = slug.toLowerCase();
    if (viewAfterDonation[key] case final view?) myRegistrations[key] = view;
    return myRegistrations[key]?.money?.amountToPay ?? 0;
  }

  /// Family cancellations (#333), by slug, newest last.
  final cancelledMine = <String>[];

  /// A `details.reason` the next [cancelMyRegistration] refuses with.
  String? cancelRefusal;

  /// What My registration shows after cancelling, by slug.
  final viewAfterCancel = <String, MyRegistrationView>{};

  @override
  Future<int?> cancelMyRegistration(String slug) async {
    calls.add('cancelMyRegistration:$slug');
    _maybeFail();
    final refusal = cancelRefusal;
    if (refusal != null) {
      cancelRefusal = null;
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Refused.',
        details: {'reason': refusal},
      );
    }
    cancelledMine.add(slug);
    final key = slug.toLowerCase();
    final refund = myRegistrations[key]?.money?.cancelRefund;
    if (viewAfterCancel[key] case final view?) myRegistrations[key] = view;
    return refund;
  }

  @override
  Future<void> issueRefund({
    required String eventId,
    required String registrationId,
    required int amount,
    required String method,
    int donationPart = 0,
    String? reference,
    String? reason,
    required String idempotencyKey,
  }) async => _money(
    'issueRefund',
    registrationId,
    idempotencyKey,
    {
      'amount': amount,
      'method': method,
      'donationPart': donationPart,
      'reference': reference,
      'reason': reason,
    },
    (m) => _copy(
      m,
      refunded: m.refunded + amount - donationPart,
      donationReceived: m.donationReceived - donationPart,
      cardRefundable: method == 'card'
          ? m.cardRefundable - amount
          : m.cardRefundable,
      refundRequest: m.refundRequest == null
          ? null
          : RefundRequest(
              amount: m.refundRequest!.amount,
              suggested: m.refundRequest!.suggested,
              percent: m.refundRequest!.percent,
              at: m.refundRequest!.at,
              status: RefundRequestStatus.refunded,
            ),
      history: [
        MoneyHistoryEntry(
          id: idempotencyKey,
          kind: MoneyEntryKind.refund,
          amount: amount,
          method: method,
          reference: reference,
          reason: reason,
          by: 'You',
        ),
        ...m.history,
      ],
    ),
  );

  @override
  Future<void> dismissRefundRequest({
    required String eventId,
    required String registrationId,
    required String reason,
  }) async => _money(
    'dismissRefundRequest',
    registrationId,
    'dismiss:$registrationId',
    {'reason': reason},
    (m) => _copy(
      m,
      refundRequest: RefundRequest(
        amount: m.refundRequest?.amount ?? 0,
        suggested: m.refundRequest?.suggested ?? RefundSuggestion.policy,
        status: RefundRequestStatus.dismissed,
        reason: reason,
      ),
    ),
  );

  /// What [getRefundsDue] answers, by event ID.
  final refundsDue = <String, RefundsDue>{};

  @override
  Future<RefundsDue> getRefundsDue(String eventId) async {
    calls.add('getRefundsDue:$eventId');
    _maybeFail();
    return refundsDue[eventId] ?? const RefundsDue(currency: 'USD');
  }

  /// Events cancelled (#333), newest last, and what the next one answers.
  final eventsCancelled = <String>[];
  ({int cancelled, int refundsDue}) cancelEventResult = (
    cancelled: 0,
    refundsDue: 0,
  );

  @override
  Future<({int cancelled, int refundsDue})> cancelEvent(String eventId) async {
    calls.add('cancelEvent:$eventId');
    _maybeFail();
    eventsCancelled.add(eventId);
    return cancelEventResult;
  }

  /// Receipts asked for (#332), newest last: `slug-or-eventId:number`.
  final receiptsAsked = <String>[];

  /// A `details.reason` the next [getReceipt] refuses with, then clears.
  String? receiptRefusal;

  @override
  Future<({String filename, Uint8List pdf})> getReceipt({
    String? slug,
    String? eventId,
    required String number,
  }) async {
    calls.add('getReceipt:$number');
    _maybeFail();
    final refusal = receiptRefusal;
    if (refusal != null) {
      receiptRefusal = null;
      throw FirebaseFunctionsException(
        code: 'not-found',
        message: 'Refused.',
        details: {'reason': refusal},
      );
    }
    receiptsAsked.add('${slug ?? eventId}:$number');
    return (
      filename: '$number.pdf',
      pdf: Uint8List.fromList(utf8.encode('%PDF-receipt $number')),
    );
  }

  @override
  Future<void> disconnectStripe(String eventId) async {
    calls.add('disconnectStripe:$eventId');
    _maybeFail();
    _stripeRefusal();
    stripeActions.add('disconnect:$eventId');
    await firestore?.doc('events/$eventId/moneyAccount/current').set({
      'accountId': null,
      'status': 'notConnected',
    });
  }

  /// What [previewCategories] answers, by event (#351); none moves when
  /// missing.
  final categoryPreviews = <String, CategoryPreview>{};

  /// Every [saveCategories], newest last: `existing`, `fees` and the age
  /// groups' maps.
  final categorySaves = <Map<String, Object?>>[];

  /// A `details.reason` the next [saveCategories] refuses with, then clears.
  String? categoryRefusal;

  @override
  Future<CategoryPreview> previewCategories({
    required String eventId,
    required List<EventCategory> categories,
  }) async {
    calls.add('previewCategories:$eventId');
    _maybeFail();
    return categoryPreviews[eventId] ?? const CategoryPreview();
  }

  @override
  Future<int> saveCategories({
    required String eventId,
    required List<EventCategory> categories,
    ExistingPeople existing = ExistingPeople.keep,
    MovedFees fees = MovedFees.keep,
  }) async {
    calls.add('saveCategories:$eventId');
    _maybeFail();
    final refusal = categoryRefusal;
    if (refusal != null) {
      categoryRefusal = null;
      throw FirebaseFunctionsException(
        code: 'permission-denied',
        message: 'Refused.',
        details: {'reason': refusal},
      );
    }
    categorySaves.add({
      'existing': existing.name,
      'fees': fees.name,
      'categories': [for (final c in categories) c.toMap()],
    });
    await firestore?.doc('events/$eventId').update({
      'settings.categories': [for (final c in categories) c.toMap()],
    });
    return existing == ExistingPeople.move
        ? categoryPreviews[eventId]?.total ?? 0
        : 0;
  }

  /// Every Zelle and check report sent (#328), newest last, as sent.
  final paymentReportsSent = <Map<String, Object?>>[];

  /// A `details.reason` the next [reportPayment] refuses with, then clears.
  String? reportRefusal;

  @override
  Future<void> reportPayment({
    required String slug,
    required ReportMethod method,
    required int amount,
    required String sentOn,
    String? senderName,
    String? checkNumber,
    required String idempotencyKey,
  }) async {
    calls.add('reportPayment:$slug');
    _maybeFail();
    final refusal = reportRefusal;
    if (refusal != null) {
      reportRefusal = null;
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Refused.',
        details: {'reason': refusal},
      );
    }
    paymentReportsSent.add({
      'slug': slug,
      'method': method.name,
      'amount': amount,
      'sentOn': sentOn,
      'senderName': senderName,
      'checkNumber': checkNumber,
      'idempotencyKey': idempotencyKey,
    });
  }

  /// The money a report's registration holds, and the report.
  (String, PaymentReport)? _report(String reportId) {
    for (final m in groupMoney.values) {
      final r = m.reports.where((r) => r.id == reportId).firstOrNull;
      if (r != null) return (m.registrationId, r);
    }
    return null;
  }

  @override
  Future<void> confirmPaymentReport({
    required String eventId,
    required String reportId,
    required int amount,
    int? donationPart,
  }) async {
    final found = _report(reportId);
    final registrationId = found?.$1 ?? '';
    _money(
      'confirmPaymentReport',
      registrationId,
      'report:$reportId',
      {'reportId': reportId, 'amount': amount, 'donationPart': donationPart},
      (m) => _copy(
        m,
        paid: m.paid + amount - (donationPart ?? 0),
        donationReceived: m.donationReceived + (donationPart ?? 0),
        pending: (m.pending - found!.$2.amount).clamp(0, 1 << 31),
        reports: [...m.reports.where((r) => r.id != reportId)],
        history: [
          MoneyHistoryEntry(
            id: 'report:$reportId',
            kind: MoneyEntryKind.payment,
            amount: amount,
            method: found.$2.method.name,
            reference: found.$2.checkNumber ?? found.$2.senderName,
            by: 'You',
            at: DateTime.utc(2027, 2, 10),
          ),
          ...m.history,
        ],
      ),
    );
  }

  @override
  Future<void> rejectPaymentReport({
    required String eventId,
    required String reportId,
    required String reason,
  }) async {
    final found = _report(reportId);
    _money(
      'rejectPaymentReport',
      found?.$1 ?? '',
      'reject:$reportId',
      {'reportId': reportId, 'reason': reason},
      (m) => _copy(
        m,
        pending: (m.pending - found!.$2.amount).clamp(0, 1 << 31),
        reports: [...m.reports.where((r) => r.id != reportId)],
      ),
    );
  }

  /// The open pairs [getDuplicates] answers (#250); clearing or merging a
  /// pair removes it, as the server closes it.
  final duplicatePairs = <DuplicatePair>[];

  /// `clear:pairId`, and `merge:keepId<mergeId:keep=merge,...`.
  final duplicateActions = <String>[];

  /// A `details.reason` [mergeRegistrations] refuses with, such as
  /// `wrongStatus`.
  String? mergeRefusal;

  @override
  Future<List<DuplicatePair>> getDuplicates(String eventId) async {
    calls.add('getDuplicates:$eventId');
    _maybeFail();
    return List.of(duplicatePairs);
  }

  @override
  Future<void> clearDuplicate({
    required String eventId,
    required String pairId,
  }) async {
    calls.add('clearDuplicate:$pairId');
    _maybeFail();
    duplicateActions.add('clear:$pairId');
    duplicatePairs.removeWhere((p) => p.pairId == pairId);
  }

  @override
  Future<void> mergeRegistrations({
    required String eventId,
    required String keepId,
    required String mergeId,
    required List<({String keep, String merge})> same,
  }) async {
    calls.add('mergeRegistrations:$keepId:$mergeId');
    _maybeFail();
    if (mergeRefusal case final reason?) {
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: 'Choose two registrations to merge.',
        details: {'reason': reason},
      );
    }
    duplicateActions.add(
      'merge:$keepId<$mergeId:${same.map((s) => '${s.keep}=${s.merge}').join(',')}',
    );
    duplicatePairs.removeWhere(
      (p) => p.pairId == duplicatePairId(keepId, mergeId),
    );
  }

  /// Personal links by token (#252); any other token is no longer valid.
  final rsvpViews = <String, RsvpView>{};

  /// What [saveRsvp] was sent, in order.
  final rsvpSaves = <Map<String, Object?>>[];

  /// A refusal [saveRsvp] throws next, as `details.reason`, then clears.
  String? rsvpRefusal;

  FirebaseFunctionsException _invalidLink() => FirebaseFunctionsException(
    code: 'not-found',
    message: 'This invitation is no longer valid.',
    details: const {'reason': 'invalid'},
  );

  @override
  Future<RsvpView> getRsvp(String token) async {
    calls.add('getRsvp');
    _maybeFail();
    return rsvpViews[token] ?? (throw _invalidLink());
  }

  @override
  Future<RsvpSaved> saveRsvp(Map<String, Object?> answers) async {
    calls.add('saveRsvp');
    _maybeFail();
    if (!rsvpViews.containsKey(answers['token'])) throw _invalidLink();
    final refusal = rsvpRefusal;
    if (refusal != null) {
      rsvpRefusal = null;
      throw FirebaseFunctionsException(
        code: refusal == 'rateLimited'
            ? 'resource-exhausted'
            : 'failed-precondition',
        message: 'Refused.',
        details: {'reason': refusal},
      );
    }
    rsvpSaves.add(answers);
    final given = (answers['answers'] as Map?)?.values.toList() ?? const [];
    final extras = (answers['extras'] as List?)?.length ?? 0;
    return (
      yes: given.where((a) => a == 'yes').length + extras,
      maybe: given.where((a) => a == 'maybe').length,
      no: given.where((a) => a == 'no').length,
    );
  }

  /// Groups' personal links, by `eventId/groupId` (#252).
  final rsvpLinks = <String, RsvpLinkState>{};

  /// What [manageRsvpLink] was asked, as `action:groupId[:extraGuests]`.
  final rsvpLinkActions = <String>[];

  @override
  Future<RsvpLinkState> getRsvpLink({
    required String eventId,
    required String groupId,
  }) async {
    calls.add('getRsvpLink:$groupId');
    _maybeFail();
    return rsvpLinks['$eventId/$groupId'] ?? const RsvpLinkState();
  }

  @override
  Future<RsvpLinkState> manageRsvpLink({
    required String eventId,
    required String groupId,
    required RsvpLinkAction action,
    int? extraGuests,
  }) async {
    calls.add('manageRsvpLink:${action.name}:$groupId');
    _maybeFail();
    rsvpLinkActions.add(
      '${action.name}:$groupId'
      '${action == RsvpLinkAction.setExtraGuests ? ':$extraGuests' : ''}',
    );
    final key = '$eventId/$groupId';
    final current = rsvpLinks[key] ?? const RsvpLinkState();
    final number = rsvpLinkActions.length;
    final next = switch (action) {
      RsvpLinkAction.create when current.active => current,
      RsvpLinkAction.create || RsvpLinkAction.replace => RsvpLinkState(
        active: true,
        link: 'https://crewpoint-dev.web.app/r/token$number',
        createdAt: DateTime.utc(2026, 12, 4),
        extraGuests: current.extraGuests,
        defaultExtraGuests: current.defaultExtraGuests,
      ),
      RsvpLinkAction.turnOff => RsvpLinkState(
        defaultExtraGuests: current.defaultExtraGuests,
      ),
      RsvpLinkAction.setExtraGuests => RsvpLinkState(
        active: current.active,
        link: current.link,
        createdAt: current.createdAt,
        extraGuests: extraGuests,
        defaultExtraGuests: current.defaultExtraGuests,
      ),
    };
    rsvpLinks[key] = next;
    return next;
  }

  /// Each event's personal links, as `listRsvpLinks` returns them (#253).
  final rsvpLinkLists = <String, RsvpLinkList>{};

  /// What the delivery calls were asked, in order: `createAll`,
  /// `invite:all`, `invite:<groupId>`, `remind`.
  final rsvpDeliveryActions = <String>[];

  /// What the next invitation or reminder returns.
  RsvpSendResult nextSendResult = (sent: 1, noEmail: 0);

  /// A refusal the next one-group invitation throws, as `details.reason`.
  String? inviteRefusal;

  @override
  Future<({int created, int kept})> createRsvpLinks(String eventId) async {
    calls.add('createRsvpLinks');
    _maybeFail();
    rsvpDeliveryActions.add('createAll');
    final list = rsvpLinkLists[eventId] ?? const RsvpLinkList();
    final made = [
      for (var i = 0; i < list.withoutLink; i++)
        RsvpLinkRow(
          groupId: 'new$i',
          groupName: 'New group $i',
          link: 'https://crewpoint-dev.web.app/r/new$i',
        ),
    ];
    rsvpLinkLists[eventId] = RsvpLinkList(groups: [...list.groups, ...made]);
    return (created: made.length, kept: list.groups.length);
  }

  @override
  Future<RsvpLinkList> listRsvpLinks(String eventId) async {
    calls.add('listRsvpLinks');
    _maybeFail();
    return rsvpLinkLists[eventId] ?? const RsvpLinkList();
  }

  @override
  Future<RsvpSendResult> sendRsvpInvitations(
    String eventId, {
    String? groupId,
  }) async {
    calls.add('sendRsvpInvitations');
    _maybeFail();
    final refusal = inviteRefusal;
    if (groupId != null && refusal != null) {
      inviteRefusal = null;
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: refusal,
        details: {'reason': refusal},
      );
    }
    rsvpDeliveryActions.add('invite:${groupId ?? 'all'}');
    return nextSendResult;
  }

  @override
  Future<RsvpSendResult> remindRsvp(String eventId) async {
    calls.add('remindRsvp');
    _maybeFail();
    rsvpDeliveryActions.add('remind');
    return nextSendResult;
  }
}
