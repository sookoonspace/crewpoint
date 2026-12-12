import 'package:drift/native.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:crewpoint_app/app/core/design/theme/cp_theme.dart';
import 'package:crewpoint_app/app/features/money/presentation/money_settings_screen.dart';
import 'package:crewpoint_app/app/features/participants/presentation/group_entry_screen.dart';
import 'package:crewpoint_app/app/features/participants/presentation/photo_consent_screen.dart';
import 'package:crewpoint_app/app/features/counts/presentation/counts_screen.dart';
import 'package:crewpoint_app/app/features/schedule/presentation/agenda_screen.dart';
import 'package:crewpoint_app/app/features/schedule/presentation/schedule_screen.dart';
import 'package:crewpoint_app/app/features/schedule/presentation/session_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:crewpoint_app/app/features/budget/presentation/event_budget_page.dart';
import 'package:crewpoint_app/app/features/chat/presentation/event_chat_page.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/event_dashboard_screen.dart';
import 'package:crewpoint_app/app/features/tasks/presentation/event_tasks_page.dart';
import 'package:crewpoint_app/app/core/database/app_database.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/core/services/device_timezone.dart';
import 'package:crewpoint_app/app/core/widgets/event_guard.dart';
import 'package:crewpoint_app/app/features/auth/application/auth_provider.dart';
import 'package:crewpoint_app/app/features/auth/data/auth_repository.dart';
import 'package:crewpoint_app/app/features/auth/domain/models/app_user.dart';
import 'package:crewpoint_app/app/features/chat/application/people_by_id_provider.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/expense_access.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/role.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/expense_access_screen.dart';
import 'package:crewpoint_app/app/features/participants/presentation/fields_screen.dart';
import 'package:crewpoint_app/app/features/money/presentation/money_screen.dart';
import 'package:crewpoint_app/app/features/money/presentation/refunds_due_screen.dart';
import 'package:crewpoint_app/app/features/registration/presentation/registration_settings_screen.dart';
import 'package:crewpoint_app/app/features/registration/presentation/waiver_editor_screen.dart';
import 'package:crewpoint_app/app/features/registration/presentation/waitlist_screen.dart';
import 'package:crewpoint_app/app/features/registration/presentation/registration_summary_screen.dart';
import 'package:crewpoint_app/app/features/registration/presentation/rsvp_links_screen.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart'
    show RsvpDelivery;
import 'package:crewpoint_app/app/features/registration/presentation/duplicates_screen.dart';
import 'package:crewpoint_app/app/features/registration/presentation/group_registration_screen.dart';
import 'package:crewpoint_app/l10n/gen/app_localizations.dart';
import 'package:crewpoint_app/app/features/participants/presentation/import_screen.dart';
import 'package:crewpoint_app/app/features/participants/presentation/link_requests_screen.dart';
import 'package:crewpoint_app/app/core/router/app_router.dart'
    show expensePage, participantPage, taskPage;
import 'package:crewpoint_app/app/features/participants/presentation/roster_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/member_management_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/crews_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/member_detail_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/role_editor_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/roles_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/transfer_screen.dart';

import 'fake_member_calls.dart';
import 'member_docs.dart';

class _StubAuthNotifier extends AuthNotifier {
  _StubAuthNotifier(this._user)
    : super(authRepository: _UnusedAuthRepository());
  final AppUser _user;

  @override
  AuthState build() => Authenticated(_user);
}

class _UnusedAuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Auth not exercised in test');
}

/// The Members, Member detail, Roles and Role editor screens over a fake
/// Firestore, with [FakeMemberCalls] writing what the server would.
///
/// The event `evt` is published, owned by `owner`, with `sam` as a
/// Participant. [currentUser] chooses who is signed in.
class RolesHarness {
  RolesHarness({required String signedInAs, this.initialLocation})
    : currentUser = AppUser(uid: signedInAs, email: '$signedInAs@example.com'),
      firestore = FakeFirebaseFirestore(),
      database = AppDatabase(NativeDatabase.memory()) {
    calls = FakeMemberCalls(firestore: firestore)..actingAs = signedInAs;
  }

  static const eventId = 'evt';
  static const names = {'owner': 'Olivia', 'sam': 'Sam', 'ana': 'Ana'};

  final AppUser currentUser;
  final FakeFirebaseFirestore firestore;
  final AppDatabase database;
  final String? initialLocation;
  late final FakeMemberCalls calls;

  /// Seeds the event and a member document for each person, with these roles.
  /// [expenseAccess] is stored on the event and applied to permissions, as
  /// the server does (Req 38).
  Future<void> seed({
    Map<String, List<String>> roles = const {
      'owner': ['owner'],
      'sam': ['participant'],
    },
    ExpenseAccess? expenseAccess,
    Map<String, List<String>> groupIds = const {},
  }) async {
    final presets = resolveRoles(RoleCatalogue.current, const {});
    final access = expenseAccess ?? const ExpenseAccess.everyone();
    for (final entry in roles.entries) {
      final groups = groupIds[entry.key] ?? const <String>[];
      final permissions = computePermissions(
        entry.value,
        presets,
        readsAllExpenses: access.readsAll(entry.key, entry.value),
      );
      await firestore.doc('events/$eventId/members/${entry.key}').set({
        'uid': entry.key,
        'roleIds': entry.value,
        'permissions': [
          for (final p in RoleCatalogue.current.permissions)
            if (permissions.contains(p) ||
                (p == 'group.editOwn' && groups.isNotEmpty))
              p,
        ],
        if (groups.isNotEmpty) 'groupIds': groups,
      });
      // What the server keeps for the member picker (Req 43a).
      final name = names[entry.key] ?? entry.key;
      await firestore.doc('events/$eventId/profiles/${entry.key}').set({
        'uid': entry.key,
        'displayName': name,
        'sortName': name.toLowerCase(),
        'inEvent': true,
      });
    }
    await firestore.doc('events/$eventId').set({
      'id': eventId,
      'title': 'Convention',
      'creatorId': 'owner',
      'adminIds': [
        for (final e in roles.entries)
          if (e.value.any(
            (r) => const {'owner', 'coOwner', 'admin'}.contains(r),
          ))
            e.key,
      ],
      'memberIds': roles.keys.toList(),
      'memberCount': roles.length,
      'status': 'published',
      'currency': 'USD',
      if (expenseAccess != null)
        'settings': {'expenseAccess': expenseAccess.toMap()},
    });
  }

  late final GoRouter router = GoRouter(
    initialLocation: initialLocation ?? '/dashboard/event/$eventId/members',
    routes: [
      GoRoute(
        path: '/dashboard',
        builder: (_, _) => const Scaffold(body: Text('dashboard')),
        routes: [
          GoRoute(
            path: 'event/:eventId',
            builder: (_, _) => const Scaffold(body: Text('event')),
            routes: [
              // The event hub and module pages, for the role matrix (#70).
              GoRoute(
                path: 'hub',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => EventDashboardScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'tasks',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => EventTasksPage(event: event),
                ),
                routes: [
                  GoRoute(
                    path: ':taskId',
                    pageBuilder: (context, state) =>
                        taskPage(context, state, eventId: eventId),
                  ),
                ],
              ),
              GoRoute(
                path: 'budget',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => EventBudgetPage(event: event),
                ),
                routes: [
                  GoRoute(
                    path: ':expenseId',
                    pageBuilder: (context, state) =>
                        expensePage(context, state, eventId: eventId),
                  ),
                ],
              ),
              GoRoute(
                path: 'chat',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => EventChatPage(event: event),
                ),
              ),
              GoRoute(
                path: 'members',
                builder: (_, state) => EventGuard(
                  eventId: eventId,
                  child: (event) => MemberManagementScreen(
                    event: event,
                    currentUserId: currentUser.uid,
                  ),
                ),
                routes: [
                  GoRoute(
                    path: ':uid',
                    builder: (_, state) => EventGuard(
                      eventId: eventId,
                      child: (event) => MemberDetailScreen(
                        event: event,
                        uid: state.pathParameters['uid']!,
                      ),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: 'fields',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => FieldsScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'people',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => RosterScreen(event: event),
                ),
                routes: [
                  GoRoute(
                    path: 'import',
                    builder: (_, state) => EventGuard(
                      eventId: eventId,
                      child: (event) => ImportScreen(
                        event: event,
                        jobId: state.uri.queryParameters['job'],
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'duplicates',
                    builder: (_, _) => EventGuard(
                      eventId: eventId,
                      child: (event) => DuplicatesScreen(event: event),
                    ),
                    routes: [
                      GoRoute(
                        path: ':pairId',
                        builder: (_, state) => EventGuard(
                          eventId: eventId,
                          child: (event) => MergeDuplicatesScreen(
                            event: event,
                            pairId: state.pathParameters['pairId'] ?? '',
                          ),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'registration/:groupId',
                    builder: (_, state) => EventGuard(
                      eventId: eventId,
                      child: (event) => GroupRegistrationScreen(
                        event: event,
                        groupId: state.pathParameters['groupId'] ?? '',
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'links',
                    builder: (_, _) => EventGuard(
                      eventId: eventId,
                      child: (event) => LinkRequestsScreen(event: event),
                    ),
                  ),
                  GoRoute(
                    path: 'group-entry',
                    builder: (_, state) => EventGuard(
                      eventId: eventId,
                      child: (event) => GroupEntryScreen(
                        event: event,
                        groupId: state.uri.queryParameters['group'],
                        editing: state.uri.queryParameters['mode'] == 'edit',
                      ),
                    ),
                  ),
                  GoRoute(
                    path: ':participantId',
                    pageBuilder: (context, state) =>
                        participantPage(context, state, eventId: eventId),
                  ),
                ],
              ),
              GoRoute(
                path: 'settings/expenses',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => ExpenseAccessScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'settings/money',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => MoneySettingsScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'settings/registration',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => RegistrationSettingsScreen(event: event),
                ),
                routes: [
                  GoRoute(
                    path: 'waivers/:waiverId',
                    builder: (_, state) => EventGuard(
                      eventId: eventId,
                      child: (event) => WaiverEditorScreen(
                        event: event,
                        waiverId: state.pathParameters['waiverId'] ?? 'new',
                      ),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: 'transfer',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => TransferScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'crews',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => CrewsScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'counts',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => CountsScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'registration',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => RegistrationSummaryScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'money',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => MoneyScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'money/refunds',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => RefundsDueScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'registration/links',
                builder: (_, state) => EventGuard(
                  eventId: eventId,
                  child: (event) => RsvpLinksScreen(
                    event: event,
                    initialState: switch (state.uri.queryParameters['state']) {
                      final String name => RsvpDelivery.parse(name),
                      null => null,
                    },
                  ),
                ),
              ),
              GoRoute(
                path: 'waitlist',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => WaitlistScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'photo-consent',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => PhotoConsentScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'agenda',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => AgendaScreen(event: event),
                ),
              ),
              GoRoute(
                path: 'schedule',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => ScheduleScreen(event: event),
                ),
                routes: [
                  GoRoute(
                    path: ':sessionId',
                    builder: (_, state) => EventGuard(
                      eventId: eventId,
                      child: (event) => SessionScreen(
                        event: event,
                        sessionId: state.pathParameters['sessionId']!,
                      ),
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: 'roles',
                builder: (_, _) => EventGuard(
                  eventId: eventId,
                  child: (event) => RolesScreen(event: event),
                ),
                routes: [
                  GoRoute(
                    path: ':roleId',
                    builder: (_, state) => EventGuard(
                      eventId: eventId,
                      child: (event) => RoleEditorScreen(
                        event: event,
                        roleId: state.pathParameters['roleId']!,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  /// With [themeMode], the app uses the design system's themes in that mode;
  /// without, Flutter's default theme, as older journeys expect.
  /// [locale] shows the app in that language, as gen-l10n would.
  Widget buildApp({
    List<Override> overrides = const [],
    ThemeMode? themeMode,
    Locale? locale,
  }) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        firestoreProvider.overrideWithValue(firestore),
        membershipsSourceProvider.overrideWithValue(fakeMemberships(firestore)),
        deviceTimezoneProvider.overrideWithValue(
          const LocalNameDeviceTimezone(),
        ),
        authProvider.overrideWith(() => _StubAuthNotifier(currentUser)),
        memberCallsProvider.overrideWithValue(calls),
        ...overrides,
        // Fake Firestore streams wait for real time, so names come from
        // here, as profiles would.
        eventProfileProvider.overrideWith(
          (ref, key) => Stream.value(
            names[key.uid] == null
                ? null
                : AppUser(uid: key.uid, email: '', displayName: names[key.uid]),
          ),
        ),
        peopleByIdProvider.overrideWith(
          (ref, eventId) async => {
            for (final uid in names.keys)
              if (names[uid] != null)
                uid: AppUser(
                  uid: uid,
                  email: '$uid@example.com',
                  displayName: names[uid],
                ),
          },
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: themeMode == null ? null : CpTheme.light(),
        darkTheme: themeMode == null ? null : CpTheme.dark(),
        themeMode: themeMode ?? ThemeMode.system,
        locale: locale,
        localizationsDelegates: locale == null
            ? null
            : AppLocalizations.localizationsDelegates,
        supportedLocales: locale == null
            ? const [Locale('en', 'US')]
            : AppLocalizations.supportedLocales,
      ),
    );
  }
}
