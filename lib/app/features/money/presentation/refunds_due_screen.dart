import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/format/event_time.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/core/widgets/content_max_width.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/event.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/role_views.dart'
    show AdminNote, AdminScaffold, NoAccessView;
import 'package:crewpoint_app/app/features/money/domain/group_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_format.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart'
    show RefundSuggestion;

const _k = 'money.refunds';

/// The Refund due list for an event (#333), through `getRefundsDue`; not
/// retried on its own, as it is read again on return from a group.
final refundsDueProvider = FutureProvider.autoDispose
    .family<RefundsDue, String>(
      (ref, eventId) => ref.watch(memberCallsProvider).getRefundsDue(eventId),
      retry: (_, _) => null,
    );

/// `money/refunds` (Spec #321 Req 33c, 35; #333), for money.read: every
/// group owing a refund or with an open refund request, largest first,
/// with why (they cancelled, the organizer cancelled, the event was
/// cancelled, paid more than the fee) and what was asked. Each row opens
/// the group's registration, where Finance refunds or dismisses. After
/// Cancel event it says so at the top.
class RefundsDueScreen extends ConsumerWidget {
  const RefundsDueScreen({super.key, required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings.money;
    final cp = context.cp;
    final me = ref.watch(currentUserIdProvider) ?? '';
    if (!event.can(me, 'money.read')) {
      return AdminScaffold(title: s.refundsTitle, body: const NoAccessView());
    }
    final view = ref.watch(refundsDueProvider(event.id));
    final locale = Localizations.localeOf(context).toLanguageTag();
    final muted = cp.type.bodyMedium.copyWith(color: cp.colors.textMuted);

    List<Widget> rows(RefundsDue v) {
      String amount(int cents) => formatMoney(cents, v.currency);
      String why(RefundDueRow r) => switch (r.cancelReason) {
        _ when !r.cancelled => s.refundsOverpaid,
        'byGroup' => s.refundsByGroup,
        'eventCancelled' => s.refundsEventCancelled,
        _ => s.refundsByCommittee,
      };
      return [
        if (v.cancelledAt case final at?)
          AdminNote(
            s.refundsCancelled(
              DateFormat.yMMMd(locale).format(inEventZone(at, event.timeZone)),
            ),
            icon: CpIcons.statusInfo,
          ),
        Text(s.refundsHelp, style: muted),
        if (v.rows.isEmpty)
          CpEmptyState(
            key: const Key('$_k.empty'),
            icon: CpIcons.statusDone,
            title: s.refundsEmpty,
          )
        else ...[
          Text(
            s.refundsTotal(amount(v.total)),
            key: const Key('$_k.total'),
            style: cp.type.titleMedium.copyWith(color: cp.colors.text),
          ),
          CpCard(
            key: const Key('$_k.list'),
            child: CpRowGroup(
              children: [
                for (final r in v.rows)
                  CpListRow(
                    key: Key('$_k.row.${r.registrationId}'),
                    leading: Icon(
                      CpIcons.paymentRefunded,
                      size: cp.sizes.iconMd,
                      color: cp.colors.due,
                    ),
                    title: r.groupName.isEmpty
                        ? context.strings.links.unnamed
                        : r.groupName,
                    subtitle: [
                      why(r),
                      if (r.request case final request? when request.open)
                        request.suggested == RefundSuggestion.full
                            ? s.refundRequestFull(amount(request.amount))
                            : s.refundsRequested(amount(request.amount)),
                    ].join(' · '),
                    trailing: Text(
                      amount(r.refundDue),
                      style: cp.type.bodyLarge.copyWith(color: cp.colors.text),
                    ),
                    onTap: r.groupId == null
                        ? null
                        : () async {
                            await context.push(
                              '/dashboard/event/${event.id}/people/'
                              'registration/${r.groupId}',
                            );
                            ref.invalidate(refundsDueProvider(event.id));
                          },
                  ),
              ],
            ),
          ),
        ],
      ];
    }

    return AdminScaffold(
      title: s.refundsTitle,
      body: ListView(
        key: const Key('$_k.body'),
        padding: EdgeInsets.all(cp.space.lg),
        children: [
          ContentMaxWidth(
            maxWidth: cp.sizes.phoneColumn,
            child: view.when(
              loading: () => CpLoadingState.rows(
                key: const Key('$_k.loading'),
                semanticLabel: s.refundsTitle,
              ),
              error: (_, _) => CpErrorState(
                key: const Key('$_k.error'),
                title: s.refundsFailed,
                retryLabel: context.strings.registerForm.retry,
                retryKey: const Key('$_k.retry'),
                onRetry: () => ref.invalidate(refundsDueProvider(event.id)),
              ),
              data: (v) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: cp.space.lg,
                children: rows(v),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
