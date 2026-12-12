import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:crewpoint_app/app/core/design/layout/cp_list_detail.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/design/layout/cp_shell.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/widgets/module_guard.dart';
import 'package:crewpoint_app/app/features/counts/presentation/counts_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/setup_checklist_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/template_picker_screen.dart';
import 'package:crewpoint_app/app/features/schedule/presentation/agenda_screen.dart';
import 'package:crewpoint_app/app/features/schedule/presentation/schedule_screen.dart';
import 'package:crewpoint_app/app/features/schedule/presentation/session_screen.dart';
import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/env/app_flavor.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/core/widgets/event_guard.dart';
import 'package:crewpoint_app/app/features/auth/presentation/widgets/email_unverified_banner.dart';
import 'package:crewpoint_app/app/features/profile/presentation/edit_profile_screen.dart';
import 'package:crewpoint_app/app/features/profile/presentation/notification_settings_screen.dart';
import 'package:crewpoint_app/app/features/profile/presentation/privacy_dashboard_screen.dart';
import 'package:crewpoint_app/app/features/profile/presentation/profile_screen.dart';
import 'package:crewpoint_app/app/features/auth/presentation/auth_gate_screen.dart';
import 'package:crewpoint_app/app/features/dev/presentation/design_gallery_screen.dart';
import 'package:crewpoint_app/app/features/dev/presentation/dev_tools_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/application/unread_badge_provider.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/create_event_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/dashboard_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/event.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/edit_event_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/event_settings_screen.dart';
import 'package:crewpoint_app/app/features/registration/presentation/event_page_screen.dart';
import 'package:crewpoint_app/app/features/registration/presentation/registration_sign_in_gate.dart';
import 'package:crewpoint_app/app/features/registration/presentation/rsvp_screen.dart';
import 'package:crewpoint_app/app/features/registration/presentation/registration_form_screen.dart';
import 'package:crewpoint_app/app/features/registration/presentation/accept_group_invite_screen.dart';
import 'package:crewpoint_app/app/features/registration/presentation/my_registration_screen.dart';
import 'package:crewpoint_app/app/features/auth/presentation/email_link_screen.dart';
import 'package:crewpoint_app/app/features/money/presentation/money_settings_screen.dart';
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
import 'package:crewpoint_app/app/features/dashboard/presentation/expense_access_screen.dart';
import 'package:crewpoint_app/app/features/participants/presentation/group_entry_screen.dart';
import 'package:crewpoint_app/app/features/participants/presentation/photo_consent_screen.dart';
import 'package:crewpoint_app/app/features/participants/presentation/fields_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/join_screen.dart';
import 'package:crewpoint_app/app/features/participants/presentation/account_link_listener.dart';
import 'package:crewpoint_app/app/features/participants/presentation/import_screen.dart';
import 'package:crewpoint_app/app/features/participants/presentation/link_requests_screen.dart';
import 'package:crewpoint_app/app/features/participants/presentation/participant_screen.dart';
import 'package:crewpoint_app/app/features/participants/presentation/roster_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/event_dashboard_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/member_management_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/crews_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/member_detail_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/role_editor_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/roles_screen.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/transfer_screen.dart';
import 'package:crewpoint_app/app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:crewpoint_app/app/features/budget/presentation/budget_ledger_screen.dart';
import 'package:crewpoint_app/app/features/budget/presentation/event_budget_page.dart';
import 'package:crewpoint_app/app/features/budget/presentation/expense_detail_page.dart';
import 'package:crewpoint_app/app/features/chat/presentation/chat_inbox_screen.dart';
import 'package:crewpoint_app/app/features/chat/presentation/event_chat_page.dart';
import 'package:crewpoint_app/app/features/tasks/presentation/event_task_detail_page.dart';
import 'package:crewpoint_app/app/features/tasks/presentation/event_tasks_page.dart';
import 'package:crewpoint_app/app/features/tasks/presentation/my_tasks_screen.dart';

/// Route paths.
abstract final class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String auth = '/auth';
  static const String dashboard = '/dashboard';
  static const String tasks = '/tasks';
  static const String chat = '/chat';
  static const String budget = '/budget';
  static const String profile = '/profile';
  static const String privacyDashboard = '/profile/privacy-dashboard';
  static const String notificationSettings = '/profile/notifications';

  /// Dev-only diagnostic console. Registered conditionally — see
  /// `app_router.dart` and only reachable on `AppFlavor.dev` builds.
  static const String devTools = '/profile/dev-tools';

  /// Dev-only Design gallery (Spec #186 Req 17), under Dev Tools.
  static const String designGallery = '/profile/dev-tools/design-gallery';

  /// Where an invite link lands (Req 47), outside the signed-in shell.
  static const String join = '/join';

  /// An event's public page, `/e/:eventSlug` (Spec #233 Req 9; #240).
  static const String eventPage = '/e';

  /// A personal RSVP link, `/r/:token` (Spec #233 Req 9, 13).
  static const String rsvp = '/r';

  /// Where an email sign-in link opens (Spec #233 Req 12; #241).
  static const String emailLink = '/auth/link';
}

/// Paths that come back after onboarding and sign-in: invite links, event
/// pages and personal links. Nothing else can be named in `from`.
const _returnable = [
  '${AppRoutes.join}/',
  '${AppRoutes.eventPage}/',
  '${AppRoutes.rsvp}/',
];

/// Event pages, personal links and email sign-in links need no sign-in and
/// skip onboarding, for signed-out, new and signed-in visitors alike (Spec
/// #233 Req 9). Someone who signs in only to register sees onboarding the
/// next time they open the app anywhere else.
bool _isPublic(String location) =>
    location.startsWith('${AppRoutes.eventPage}/') ||
    location.startsWith('${AppRoutes.rsvp}/') ||
    location == AppRoutes.emailLink;

/// Where to go back to after onboarding and sign-in: only invite links,
/// event pages and personal links (Req 47; Spec #233 Req 9), so `from` can
/// never send anyone elsewhere.
String? _returnTo(GoRouterState state) {
  final from = state.uri.queryParameters['from'];
  return from != null && _returnable.any(from.startsWith) ? from : null;
}

String _withReturn(String target, String? from) =>
    from == null ? target : '$target?from=${Uri.encodeComponent(from)}';

/// Creates the app router.
///
/// [isOnboardingComplete] / [isAuthenticated] are called fresh on every
/// redirect evaluation so the router can be constructed ONCE and refreshed
/// in place when auth or onboarding state changes — instead of recreating
/// the router on every Riverpod-driven `MyApp.build` (the old pattern,
/// which destroyed modal routes mid-deletion and reproduced the GoRouter
/// "code-blob + Home" page).
///
/// [refreshListenable] (optional) — if provided, GoRouter re-runs the
/// redirect chain every time the listenable notifies. Wire it to a
/// `ChangeNotifier` that fires on auth/onboarding flips.
///
/// [onRouteChanged] (optional) is called with the matched location on each
/// navigation — used to keep `currentRouteProvider` in sync.
///
/// [initialLocation] (optional) overrides the default landing path; tests
/// use this to pump unmatched routes against [errorBuilder].
GoRouter createRouter({
  required bool Function() isOnboardingComplete,
  required bool Function() isAuthenticated,
  Listenable? refreshListenable,
  void Function(String location)? onRouteChanged,
  String initialLocation = AppRoutes.dashboard,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    errorBuilder: (_, state) => _RouterErrorScreen(
      attemptedLocation: state.uri.toString(),
      error: state.error?.toString(),
    ),
    redirect: (context, state) {
      final location = state.matchedLocation;
      onRouteChanged?.call(location);

      if (_isPublic(location)) return null;

      final onboardingDone = isOnboardingComplete();
      final authed = isAuthenticated();
      // An invite link opened before onboarding or sign-in is kept, and
      // opened again once they are done (Req 47).
      final joining = location.startsWith('${AppRoutes.join}/')
          ? state.uri.toString()
          : null;
      final from = joining ?? _returnTo(state);

      if (!onboardingDone && location != AppRoutes.onboarding) {
        return _withReturn(AppRoutes.onboarding, from);
      }

      if (onboardingDone && location == AppRoutes.onboarding) {
        return authed
            ? (from ?? AppRoutes.dashboard)
            : _withReturn(AppRoutes.auth, from);
      }

      if (!authed &&
          location != AppRoutes.auth &&
          location != AppRoutes.onboarding) {
        return _withReturn(AppRoutes.auth, from);
      }

      if (authed && location == AppRoutes.auth) {
        return from ?? AppRoutes.dashboard;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '${AppRoutes.join}/:code',
        builder: (_, state) =>
            JoinScreen(code: state.pathParameters['code'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.emailLink,
        builder: (_, state) => EmailLinkScreen(
          link: '${AppFlavor.current.legalBaseUrl}${state.uri}',
          to: state.uri.queryParameters['to'],
        ),
      ),
      GoRoute(
        path: '${AppRoutes.rsvp}/:token',
        builder: (_, state) =>
            RsvpScreen(token: state.pathParameters['token'] ?? ''),
      ),
      GoRoute(
        path: '${AppRoutes.eventPage}/:eventSlug',
        builder: (_, state) =>
            EventPageScreen(slug: state.pathParameters['eventSlug'] ?? ''),
        routes: [
          GoRoute(
            path: 'register',
            builder: (_, state) {
              final slug = state.pathParameters['eventSlug'] ?? '';
              // A "complete your registration" link (#249).
              final complete = state.uri.queryParameters['complete'];
              return RegistrationSignInGate(
                slug: slug,
                returnTo: complete == null
                    ? '/e/$slug/register'
                    : '/e/$slug/register?complete=$complete',
                child: RegistrationFormScreen(slug: slug, complete: complete),
              );
            },
          ),
          GoRoute(
            path: 'registration',
            builder: (_, state) {
              final slug = state.pathParameters['eventSlug'] ?? '';
              // An invite to become a group's linked adult (#251).
              final invite = state.uri.queryParameters['invite'];
              return RegistrationSignInGate(
                slug: slug,
                returnTo: invite == null
                    ? '/e/$slug/registration'
                    : '/e/$slug/registration?invite=$invite',
                child: invite == null
                    ? MyRegistrationScreen(slug: slug)
                    : AcceptGroupInviteScreen(slug: slug, inviteId: invite),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, _) => Consumer(
          builder: (context, ref, _) => OnboardingScreen(
            onComplete: () {
              ref.read(onboardingProvider.notifier).completeOnboarding();
            },
          ),
        ),
      ),
      GoRoute(path: AppRoutes.auth, builder: (_, _) => const AuthGateScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, navigationShell) => Consumer(
          builder: (context, ref, _) {
            // Signed-out users see no badges (currentUserIdProvider is null
            // before auth resolves). UnreadBadgeCounts() defaults to zero
            // so the un-badged path keeps the same widget identity.
            final uid = ref.watch(currentUserIdProvider);
            final badges = uid == null
                ? const UnreadBadgeCounts()
                : ref.watch(unreadBadgeProvider(uid));
            final nav = context.strings.nav;
            return CpShell(
              appName: nav.appName,
              signOutLabel: nav.signOutTooltip,
              destinations: [
                CpNavDestination(
                  id: 'home',
                  icon: CpIcons.navHome,
                  label: nav.home,
                ),
                CpNavDestination(
                  id: 'tasks',
                  icon: CpIcons.navTasks,
                  label: nav.tasks,
                  badge: badges.tasks,
                ),
                CpNavDestination(
                  id: 'chat',
                  icon: CpIcons.navChat,
                  label: nav.chat,
                  badge: badges.chat,
                ),
                CpNavDestination(
                  id: 'budget',
                  icon: CpIcons.navBudget,
                  label: nav.budget,
                  badge: badges.budget,
                ),
                CpNavDestination(
                  id: 'profile',
                  icon: CpIcons.navProfile,
                  label: nav.profile,
                ),
              ],
              currentIndex: navigationShell.currentIndex,
              onDestinationSelected: (index) => navigationShell.goBranch(
                index,
                initialLocation: index == navigationShell.currentIndex,
              ),
              onSignOut: () => ref.read(authProvider.notifier).signOut(),
              body: Column(
                children: [
                  const AccountLinkListener(),
                  const EmailUnverifiedBanner(),
                  Expanded(child: navigationShell),
                ],
              ),
            );
          },
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                builder: (_, _) => const DashboardScreen(),
                routes: [
                  // The first step of creation is a template picker (Req 63).
                  GoRoute(
                    path: 'create',
                    builder: (_, _) => const TemplatePickerScreen(),
                    routes: [
                      // One of the person's saved templates (Req 65).
                      GoRoute(
                        path: 'mine/:savedTemplateId',
                        builder: (_, state) => CreateEventScreen(
                          savedTemplateId:
                              state.pathParameters['savedTemplateId'],
                        ),
                      ),
                      GoRoute(
                        path: ':templateId',
                        builder: (_, state) => CreateEventScreen(
                          templateId: state.pathParameters['templateId']!,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'event/:eventId',
                    builder: (_, state) => EventGuard(
                      eventId: _resolveEventId(state),
                      child: (event) => EventDashboardScreen(event: event),
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => Consumer(
                            builder: (_, ref, _) =>
                                _EditEventRouteScreen(event: event),
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'settings',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => EventSettingsScreen(event: event),
                        ),
                        routes: [
                          GoRoute(
                            path: 'expenses',
                            builder: (_, state) => EventGuard(
                              eventId: _resolveEventId(state),
                              child: (event) =>
                                  ExpenseAccessScreen(event: event),
                            ),
                          ),
                          GoRoute(
                            path: 'money',
                            builder: (_, state) => EventGuard(
                              eventId: _resolveEventId(state),
                              child: (event) =>
                                  MoneySettingsScreen(event: event),
                            ),
                          ),
                          GoRoute(
                            path: 'registration',
                            builder: (_, state) => EventGuard(
                              eventId: _resolveEventId(state),
                              child: (event) =>
                                  RegistrationSettingsScreen(event: event),
                            ),
                            routes: [
                              GoRoute(
                                path: 'waivers/:waiverId',
                                builder: (_, state) => EventGuard(
                                  eventId: _resolveEventId(state),
                                  child: (event) => WaiverEditorScreen(
                                    event: event,
                                    waiverId:
                                        state.pathParameters['waiverId'] ??
                                        'new',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'members',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => Consumer(
                            builder: (_, ref, _) => MemberManagementScreen(
                              event: event,
                              currentUserId:
                                  ref.watch(currentUserIdProvider) ?? '',
                            ),
                          ),
                        ),
                        routes: [
                          GoRoute(
                            path: ':uid',
                            builder: (_, state) => EventGuard(
                              eventId: _resolveEventId(state),
                              child: (event) => MemberDetailScreen(
                                event: event,
                                uid: state.pathParameters['uid'] ?? '',
                              ),
                            ),
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'fields',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => FieldsScreen(event: event),
                        ),
                      ),
                      GoRoute(
                        path: 'people',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => RosterScreen(event: event),
                        ),
                        routes: [
                          // Before :participantId, which would match it.
                          GoRoute(
                            path: 'import',
                            builder: (_, state) => EventGuard(
                              eventId: _resolveEventId(state),
                              child: (event) => ImportScreen(
                                event: event,
                                jobId: state.uri.queryParameters['job'],
                              ),
                            ),
                          ),
                          // Before :participantId, which would match it.
                          GoRoute(
                            path: 'duplicates',
                            builder: (_, state) => EventGuard(
                              eventId: _resolveEventId(state),
                              child: (event) => DuplicatesScreen(event: event),
                            ),
                            routes: [
                              GoRoute(
                                path: ':pairId',
                                builder: (_, state) => EventGuard(
                                  eventId: _resolveEventId(state),
                                  child: (event) => MergeDuplicatesScreen(
                                    event: event,
                                    pairId:
                                        state.pathParameters['pairId'] ?? '',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          GoRoute(
                            path: 'registration/:groupId',
                            builder: (_, state) => EventGuard(
                              eventId: _resolveEventId(state),
                              child: (event) => GroupRegistrationScreen(
                                event: event,
                                groupId: state.pathParameters['groupId'] ?? '',
                              ),
                            ),
                          ),
                          GoRoute(
                            path: 'links',
                            builder: (_, state) => EventGuard(
                              eventId: _resolveEventId(state),
                              child: (event) =>
                                  LinkRequestsScreen(event: event),
                            ),
                          ),
                          // A whole group at once (Spec #186 Req 26), new or
                          // `?group=` an existing one.
                          GoRoute(
                            path: 'group-entry',
                            builder: (_, state) => EventGuard(
                              eventId: _resolveEventId(state),
                              child: (event) => GroupEntryScreen(
                                event: event,
                                groupId: state.uri.queryParameters['group'],
                                editing:
                                    state.uri.queryParameters['mode'] == 'edit',
                              ),
                            ),
                          ),
                          // From 840 px the roster with this person beside
                          // it (Spec #186 Req 23); narrower, their page.
                          GoRoute(
                            path: ':participantId',
                            pageBuilder: (context, state) => participantPage(
                              context,
                              state,
                              eventId: _resolveEventId(state),
                            ),
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'setup',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => SetupChecklistScreen(event: event),
                        ),
                      ),
                      GoRoute(
                        path: 'counts',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => CountsScreen(event: event),
                        ),
                      ),
                      GoRoute(
                        path: 'registration',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) =>
                              RegistrationSummaryScreen(event: event),
                        ),
                      ),
                      GoRoute(
                        path: 'money',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => MoneyScreen(event: event),
                        ),
                      ),
                      GoRoute(
                        path: 'money/refunds',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => RefundsDueScreen(event: event),
                        ),
                      ),
                      GoRoute(
                        path: 'registration/links',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => RsvpLinksScreen(
                            event: event,
                            initialState:
                                switch (state.uri.queryParameters['state']) {
                                  final String name => RsvpDelivery.parse(name),
                                  null => null,
                                },
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'waitlist',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => WaitlistScreen(event: event),
                        ),
                      ),
                      GoRoute(
                        path: 'photo-consent',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => PhotoConsentScreen(event: event),
                        ),
                      ),
                      GoRoute(
                        path: 'agenda',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => ModuleGuard(
                            event: event,
                            module: 'schedule',
                            child: AgendaScreen(event: event),
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'schedule',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => ModuleGuard(
                            event: event,
                            module: 'schedule',
                            child: ScheduleScreen(event: event),
                          ),
                        ),
                        routes: [
                          GoRoute(
                            path: ':sessionId',
                            builder: (_, state) => EventGuard(
                              eventId: _resolveEventId(state),
                              child: (event) => ModuleGuard(
                                event: event,
                                module: 'schedule',
                                child: SessionScreen(
                                  event: event,
                                  sessionId:
                                      state.pathParameters['sessionId'] ?? '',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'transfer',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => TransferScreen(event: event),
                        ),
                      ),
                      GoRoute(
                        path: 'crews',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => CrewsScreen(event: event),
                        ),
                      ),
                      GoRoute(
                        path: 'roles',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => RolesScreen(event: event),
                        ),
                        routes: [
                          GoRoute(
                            path: ':roleId',
                            builder: (_, state) => EventGuard(
                              eventId: _resolveEventId(state),
                              child: (event) => RoleEditorScreen(
                                event: event,
                                roleId: state.pathParameters['roleId'] ?? '',
                              ),
                            ),
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'budget',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => ModuleGuard(
                            event: event,
                            module: 'budget',
                            child: EventBudgetPage(event: event),
                          ),
                        ),
                        routes: [
                          // From 840 px the list with this expense beside
                          // it (Spec #186 Req 23); narrower, its page.
                          GoRoute(
                            path: ':expenseId',
                            pageBuilder: (context, state) => expensePage(
                              context,
                              state,
                              eventId: _resolveEventId(state),
                            ),
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'chat',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => ModuleGuard(
                            event: event,
                            module: 'chat',
                            child: EventChatPage(event: event),
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'tasks',
                        builder: (_, state) => EventGuard(
                          eventId: _resolveEventId(state),
                          child: (event) => ModuleGuard(
                            event: event,
                            module: 'tasks',
                            child: EventTasksPage(event: event),
                          ),
                        ),
                        routes: [
                          // From 840 px the list with this task beside it
                          // (Spec #186 Req 23); narrower, its page.
                          GoRoute(
                            path: ':taskId',
                            pageBuilder: (context, state) => taskPage(
                              context,
                              state,
                              eventId: _resolveEventId(state),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.tasks,
                builder: (_, _) => const MyTasksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.chat,
                builder: (_, _) => const ChatInboxScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.budget,
                builder: (_, _) => const BudgetLedgerScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (_, _) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, _) => const EditProfileScreen(),
                  ),
                  GoRoute(
                    path: 'privacy-dashboard',
                    builder: (_, _) => const PrivacyDashboardScreen(),
                  ),
                  GoRoute(
                    path: 'notifications',
                    builder: (_, _) => const NotificationSettingsScreen(),
                  ),
                  // Dev-only diagnostic console. Gated at the route
                  // level so stg / prod builds can't reach this screen
                  // even via a deep link.
                  if (AppFlavor.current == AppFlavor.dev)
                    GoRoute(
                      path: 'dev-tools',
                      builder: (_, _) => const DevToolsScreen(),
                      routes: [
                        GoRoute(
                          path: 'design-gallery',
                          builder: (_, _) => const DesignGalleryScreen(),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// Extracts the `eventId` for an event-related route. Prefers
/// `state.pathParameters['eventId']`; falls back to a regex parse of
/// `state.matchedLocation` for the (uncommon) case where GoRouter doesn't
/// propagate the parent path param into deeply nested route builders.
/// Returns the empty string for a malformed URL — `EventGuard` then
/// renders the fallback immediately.
/// The page for `people/:participantId`: from 840 px the roster with that
/// person beside it, and narrower their page alone (Spec #186 Req 23).
/// Shared with test harnesses so they route the same way.
Page<void> participantPage(
  BuildContext context,
  GoRouterState state, {
  required String eventId,
}) {
  final id = state.pathParameters['participantId']!;
  return cpListDetailPage(
    context: context,
    pageKey: state.pageKey,
    splitKey: const ValueKey('people.split'),
    child: EventGuard(
      eventId: eventId,
      child: (event) => RosterScreen(
        event: event,
        selectedId: id,
        detail: ParticipantScreen(
          // Another person is another form.
          key: ValueKey('people.detail.$id'),
          event: event,
          participantId: id,
          initialGroupId: state.uri.queryParameters['group'],
        ),
      ),
    ),
  );
}

/// The page for `tasks/:taskId`: from 840 px the Tasks list with that task
/// beside it, and narrower the task alone (Spec #186 Req 23). Shared with
/// test harnesses so they route the same way.
Page<void> taskPage(
  BuildContext context,
  GoRouterState state, {
  required String eventId,
}) {
  final id = state.pathParameters['taskId']!;
  return cpListDetailPage(
    context: context,
    pageKey: state.pageKey,
    splitKey: const ValueKey('tasks.split'),
    child: EventGuard(
      eventId: eventId,
      child: (event) => ModuleGuard(
        event: event,
        module: 'tasks',
        child: EventTasksPage(
          event: event,
          selectedId: id,
          detail: EventTaskDetailPage(
            // Another task is another page, and another form.
            key: ValueKey('tasks.detail.$id'),
            event: event,
            taskId: id,
          ),
        ),
      ),
    ),
  );
}

/// The page for `budget/:expenseId`: from 840 px the Budget list with that
/// expense beside it, and narrower the expense alone (Spec #186 Req 23).
/// Shared with test harnesses so they route the same way.
Page<void> expensePage(
  BuildContext context,
  GoRouterState state, {
  required String eventId,
}) {
  final id = state.pathParameters['expenseId']!;
  return cpListDetailPage(
    context: context,
    pageKey: state.pageKey,
    splitKey: const ValueKey('budget.split'),
    child: EventGuard(
      eventId: eventId,
      child: (event) => ModuleGuard(
        event: event,
        module: 'budget',
        child: EventBudgetPage(
          event: event,
          selectedId: id,
          detail: ExpenseDetailPage(
            // Another expense is another page, and another form.
            key: ValueKey('budget.detail.$id'),
            event: event,
            expenseId: id,
          ),
        ),
      ),
    ),
  );
}

String _resolveEventId(GoRouterState state) {
  final fromParam = state.pathParameters['eventId'];
  if (fromParam != null && fromParam.isNotEmpty) return fromParam;
  final match = RegExp(r'/event/([^/]+)').firstMatch(state.matchedLocation);
  return match?.group(1) ?? '';
}

/// Friendly fallback for unmatched routes. Replaces GoRouter's default
/// `_DefaultRouterError` (the "route blob + Home link" page the user
/// was hitting after the broken account-delete flow).
class _RouterErrorScreen extends StatelessWidget {
  const _RouterErrorScreen({this.attemptedLocation, this.error});

  final String? attemptedLocation;
  final String? error;

  @override
  Widget build(BuildContext context) {
    // Log the failing match so the cause is visible in `flutter logs` /
    // Xcode console / Cloud Logging when the screen surfaces in
    // production. Diagnostic only — does not affect render.
    if (attemptedLocation != null) {
      developer.log(
        'GoRouter unmatched route: $attemptedLocation '
        '(error: ${error ?? "no-error-object"})',
        name: 'router',
      );
    }

    final nav = context.strings.nav;
    return Scaffold(
      backgroundColor: context.cp.colors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: CpEmptyState(
            key: const Key('router.error'),
            icon: CpIcons.errorCompass,
            title: nav.pageNotFoundTitle,
            message: [
              nav.pageNotFoundBody,
              if (attemptedLocation case final tried?) nav.triedLocation(tried),
            ].join('\n'),
            actionLabel: nav.goHome,
            actionKey: const Key('router.error.goHome'),
            onAction: () => context.go(AppRoutes.dashboard),
          ),
        ),
      ),
    );
  }
}

/// Wrapper screen for the `event/:eventId/edit` route. Pushes the edit
/// form, calls `eventRepositoryProvider.updateEvent` on submit, surfaces
/// terracotta snackbar on failure.
class _EditEventRouteScreen extends ConsumerWidget {
  const _EditEventRouteScreen({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return EditEventScreen(
      initial: event,
      onSubmit: (updated) async {
        final ok = await ref.read(eventRepositoryProvider).updateEvent(updated);
        if (!context.mounted) return;
        if (ok) {
          context.pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.strings.nav.eventSaveFailed)),
          );
        }
      },
    );
  }
}
