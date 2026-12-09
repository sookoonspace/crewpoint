import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/core/widgets/content_max_width.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/event.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/role_views.dart'
    show AdminNote, AdminScaffold, NoAccessView;

/// `money` (Spec #321; #327), for money.read: the Money screen, a
/// placeholder until the finance dashboard (#337). The Registration
/// summary's money line opens it.
class MoneyScreen extends ConsumerWidget {
  const MoneyScreen({super.key, required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings.money;
    final cp = context.cp;
    final me = ref.watch(currentUserIdProvider) ?? '';
    if (!event.can(me, 'money.read')) {
      return AdminScaffold(title: s.screenTitle, body: const NoAccessView());
    }
    return AdminScaffold(
      title: s.screenTitle,
      body: ListView(
        key: const Key('money.screen.body'),
        padding: EdgeInsets.all(cp.space.lg),
        children: [
          ContentMaxWidth(
            maxWidth: cp.sizes.phoneColumn,
            child: AdminNote(
              s.screenComing(
                event.wordsIn(context.languageCode).one('group').toLowerCase(),
              ),
              icon: CpIcons.statusInfo,
            ),
          ),
        ],
      ),
    );
  }
}
