import 'dart:developer';

import 'package:cloud_functions/cloud_functions.dart';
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
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';
import 'package:crewpoint_app/app/features/registration/domain/duplicates.dart';
import 'package:crewpoint_app/app/features/registration/presentation/widgets/registration_status.dart';

const _k = 'registration.duplicates';

/// The open likely-duplicate pairs (#250), through `getDuplicates`.
final duplicatesProvider = FutureProvider.autoDispose
    .family<List<DuplicatePair>, String>(
      (ref, eventId) => ref.watch(memberCallsProvider).getDuplicates(eventId),
      retry: (_, _) => null,
    );

String _sideName(BuildContext context, DuplicateSide side) =>
    side.groupName.isNotEmpty
    ? side.groupName
    : side.contactName.isNotEmpty
    ? side.contactName
    : context.strings.links.unnamed;

/// `people/duplicates` (Spec #233 Req 39; #250), for `registrations.manage`:
/// each open pair of registrations that may be the same, opening the merge
/// screen.
class DuplicatesScreen extends ConsumerWidget {
  const DuplicatesScreen({super.key, required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings.duplicates;
    final me = ref.watch(currentUserIdProvider) ?? '';
    if (!event.can(me, 'registrations.manage')) {
      return AdminScaffold(title: s.title, body: const NoAccessView());
    }
    final pairs = ref.watch(duplicatesProvider(event.id));
    final cp = context.cp;
    final Widget body = switch (pairs) {
      AsyncValue(hasValue: true, :final value) when value!.isEmpty =>
        CpEmptyState(
          key: const Key('$_k.empty'),
          icon: CpIcons.statusDone,
          title: s.noneTitle,
          message: s.noneBody,
        ),
      AsyncValue(hasValue: true, :final value) => ListView(
        key: const Key('$_k.body'),
        padding: EdgeInsets.fromLTRB(
          cp.space.lg,
          cp.space.sm,
          cp.space.lg,
          cp.space.xxl,
        ),
        children: [
          ContentMaxWidth(
            maxWidth: cp.sizes.phoneColumn,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: cp.space.lg,
              children: [
                AdminNote(s.help, icon: CpIcons.statusInfo),
                CpCard(
                  child: CpRowGroup(
                    children: [
                      for (final p in value!)
                        CpListRow(
                          key: Key('$_k.pair.${p.pairId}'),
                          leading: Icon(
                            CpIcons.actionCompare,
                            size: cp.sizes.iconMd,
                            color: cp.colors.accent,
                          ),
                          title: s.pairTitle(
                            _sideName(context, p.a),
                            _sideName(context, p.b),
                          ),
                          subtitle: s.matchCount(p.matches.length),
                          trailing: Icon(
                            CpIcons.chevronRight,
                            size: cp.sizes.iconMd,
                            color: cp.colors.textMuted,
                          ),
                          onTap: () => context.push(
                            '/dashboard/event/${event.id}/people/duplicates/${p.pairId}',
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      AsyncValue(error: _?) => CpErrorState(
        key: const Key('$_k.error'),
        title: s.loadFailed,
        retryLabel: s.retry,
        retryKey: const Key('$_k.retry'),
        onRetry: () => ref.invalidate(duplicatesProvider(event.id)),
      ),
      _ => CpLoadingState.rows(
        key: const Key('$_k.loading'),
        semanticLabel: s.title,
      ),
    };
    return AdminScaffold(title: s.title, body: body);
  }
}

/// `people/duplicates/:pairId` (Spec #233 Req 39-41; #250): the two
/// registrations side by side, which to keep, which people are the same,
/// then Merge, or Not a duplicate. Both are confirmed first.
class MergeDuplicatesScreen extends ConsumerStatefulWidget {
  const MergeDuplicatesScreen({
    super.key,
    required this.event,
    required this.pairId,
  });

  final EventModel event;
  final String pairId;

  @override
  ConsumerState<MergeDuplicatesScreen> createState() =>
      _MergeDuplicatesScreenState();
}

class _MergeDuplicatesScreenState extends ConsumerState<MergeDuplicatesScreen> {
  MergeChoice? _choice;
  bool _busy = false;

  Future<bool> _confirm({
    required String title,
    required String body,
    required String go,
  }) async {
    final s = context.strings.duplicates;
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => CpDialog(
        title: title,
        message: body,
        actions: [
          CpButton.text(
            key: const Key('$_k.confirm.cancel'),
            label: s.cancel,
            onPressed: () => Navigator.of(dialog).pop(false),
          ),
          CpButton(
            key: const Key('$_k.confirm.go'),
            label: go,
            onPressed: () => Navigator.of(dialog).pop(true),
          ),
        ],
      ),
    );
    return sure == true;
  }

  /// Runs [call]; on success shows [done] and goes back to the list.
  Future<void> _run(Future<void> Function() call, String done) async {
    final s = context.strings.duplicates;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final router = GoRouter.of(context);
    setState(() => _busy = true);
    try {
      await call();
      messenger.showSnackBar(SnackBar(content: Text(done)));
      ref.invalidate(duplicatesProvider(widget.event.id));
      if (mounted && router.canPop()) router.pop();
    } on FirebaseFunctionsException catch (e, st) {
      final changed = (e.details as Map?)?['reason'] == 'wrongStatus';
      if (!changed) log('duplicate action failed', error: e, stackTrace: st);
      messenger.showSnackBar(
        SnackBar(content: Text(changed ? s.changed : s.failed)),
      );
      if (changed) ref.invalidate(duplicatesProvider(widget.event.id));
    } on Object catch (e, st) {
      log('duplicate action failed', error: e, stackTrace: st);
      messenger.showSnackBar(SnackBar(content: Text(s.failed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _merge(MergeChoice c) async {
    final s = context.strings.duplicates;
    if (!await _confirm(
      title: s.mergeTitle,
      body: s.mergeBody(
        other: _sideName(context, c.other),
        keep: _sideName(context, c.keep),
      ),
      go: s.merge,
    )) {
      return;
    }
    await _run(
      () => ref
          .read(memberCallsProvider)
          .mergeRegistrations(
            eventId: widget.event.id,
            keepId: c.keep.registrationId,
            mergeId: c.other.registrationId,
            same: c.same,
          ),
      s.merged,
    );
  }

  Future<void> _clear() async {
    final s = context.strings.duplicates;
    if (!await _confirm(
      title: s.clearTitle,
      body: s.clearBody,
      go: s.notDuplicate,
    )) {
      return;
    }
    await _run(
      () => ref
          .read(memberCallsProvider)
          .clearDuplicate(eventId: widget.event.id, pairId: widget.pairId),
      s.cleared,
    );
  }

  /// Asks who [person] is among the kept people, or someone new.
  Future<void> _pickSame(MergeChoice c, DuplicatePerson person) async {
    final s = context.strings.duplicates;
    final cp = context.cp;
    final current = c.sameAs[person.id];
    // An empty string is "someone new"; null is dismissed.
    final picked = await showCpSheet<String>(
      context: context,
      title: s.whoIs(person.name),
      builder: (sheet) {
        Widget tick(bool on) => on
            ? Icon(
                CpIcons.check,
                size: cp.sizes.iconMd,
                color: cp.colors.accent,
              )
            : const SizedBox.shrink();
        return CpCard(
          child: CpRowGroup(
            children: [
              for (final k in c.keep.people)
                CpListRow(
                  key: Key('$_k.same.${person.id}.${k.id}'),
                  leading: CpAvatar(name: k.name),
                  title: k.name,
                  trailing: tick(current == k.id),
                  onTap: () => Navigator.of(sheet).pop(k.id),
                ),
              CpListRow(
                key: Key('$_k.same.${person.id}.new'),
                leading: Icon(
                  CpIcons.actionAdd,
                  size: cp.sizes.iconMd,
                  color: cp.colors.textMuted,
                ),
                title: s.someoneNew,
                trailing: tick(current == null),
                onTap: () => Navigator.of(sheet).pop(''),
              ),
            ],
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _choice = c.mark(person.id, picked.isEmpty ? null : picked));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.duplicates;
    final event = widget.event;
    final me = ref.watch(currentUserIdProvider) ?? '';
    if (!event.can(me, 'registrations.manage')) {
      return AdminScaffold(title: s.title, body: const NoAccessView());
    }
    final pairs = ref.watch(duplicatesProvider(event.id));
    final Widget body = switch (pairs) {
      AsyncValue(hasValue: true, :final value) => switch (value!
          .where((p) => p.pairId == widget.pairId)
          .firstOrNull) {
        null => CpEmptyState(
          key: const Key('$_k.gone'),
          icon: CpIcons.statusDone,
          title: s.gone,
        ),
        final pair => _page(
          _choice?.pair.pairId == pair.pairId
              ? _choice!
              : (_choice = MergeChoice.start(pair)),
        ),
      },
      AsyncValue(error: _?) => CpErrorState(
        key: const Key('$_k.error'),
        title: s.loadFailed,
        retryLabel: s.retry,
        retryKey: const Key('$_k.retry'),
        onRetry: () => ref.invalidate(duplicatesProvider(event.id)),
      ),
      _ => CpLoadingState.rows(
        key: const Key('$_k.loading'),
        semanticLabel: s.title,
      ),
    };
    return AdminScaffold(title: s.title, body: body);
  }

  Widget _page(MergeChoice c) {
    final s = context.strings.duplicates;
    final cp = context.cp;
    final muted = cp.type.bodyMedium.copyWith(color: cp.colors.textMuted);
    final categories = {
      for (final cat in categoriesOf(widget.event.settings)) cat.id: cat.name,
    };
    final byId = {for (final p in c.keep.people) p.id: p};
    Widget side(DuplicateSide d, {required bool kept}) => _SideCard(
      key: Key('$_k.side.${d.registrationId}'),
      side: d,
      name: _sideName(context, d),
      kept: kept,
      categories: categories,
      timeZone: widget.event.timeZone,
    );
    return ListView(
      key: const Key('$_k.merge'),
      padding: EdgeInsets.fromLTRB(
        cp.space.lg,
        cp.space.sm,
        cp.space.lg,
        cp.space.xxl,
      ),
      children: [
        ContentMaxWidth(
          maxWidth: cp.sizes.phoneColumn,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: cp.space.lg,
            children: [
              AdminNote(s.help, icon: CpIcons.statusInfo),
              // Side by side when there's room, else one above the other.
              LayoutBuilder(
                builder: (context, box) {
                  final scale = MediaQuery.textScalerOf(context).scale(1);
                  final a = side(c.pair.a, kept: c.keepA);
                  final b = side(c.pair.b, kept: !c.keepA);
                  if (box.maxWidth / scale < 520) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: cp.space.md,
                      children: [a, b],
                    );
                  }
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: cp.space.md,
                      children: [
                        Expanded(child: a),
                        Expanded(child: b),
                      ],
                    ),
                  );
                },
              ),
              CpSectionHeader(title: s.keepHeading),
              CpCard(
                padding: EdgeInsets.all(cp.space.lg),
                child: CpChoiceChips<bool>(
                  key: const Key('$_k.keep'),
                  label: s.keepLabel,
                  help: s.keepHelp,
                  required: true,
                  choices: [
                    CpChoice(
                      true,
                      _sideName(context, c.pair.a),
                      key: const Key('$_k.keep.a'),
                    ),
                    CpChoice(
                      false,
                      _sideName(context, c.pair.b),
                      key: const Key('$_k.keep.b'),
                    ),
                  ],
                  selected: {c.keepA},
                  onChanged: _busy
                      ? null
                      : (v) => setState(
                          () => _choice = c.keeping(a: v.firstOrNull ?? true),
                        ),
                ),
              ),
              CpSectionHeader(title: s.sameHeading),
              Text(s.sameHelp, style: muted),
              CpCard(
                child: CpRowGroup(
                  children: [
                    for (final p in c.other.people)
                      CpListRow(
                        key: Key('$_k.person.${p.id}'),
                        leading: CpAvatar(name: p.name),
                        title: p.name,
                        subtitle: switch (c.sameAs[p.id]) {
                          final keepId? => s.sameAs(byId[keepId]?.name ?? ''),
                          null => s.movesAsNew,
                        },
                        trailing: Icon(
                          CpIcons.chevronRight,
                          size: cp.sizes.iconMd,
                          color: cp.colors.textMuted,
                        ),
                        onTap: _busy ? null : () => _pickSame(c, p),
                      ),
                  ],
                ),
              ),
              CpButton(
                key: const Key('$_k.mergeButton'),
                label: s.merge,
                icon: CpIcons.actionMerge,
                busy: _busy,
                expand: true,
                onPressed: _busy ? null : () => _merge(c),
              ),
              CpButton.secondary(
                key: const Key('$_k.notDuplicate'),
                label: s.notDuplicate,
                expand: true,
                onPressed: _busy ? null : _clear,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One registration of the pair: group, status, contact, when it was
/// sent, and its people by name and age band.
class _SideCard extends StatelessWidget {
  const _SideCard({
    super.key,
    required this.side,
    required this.name,
    required this.kept,
    required this.categories,
    required this.timeZone,
  });

  final DuplicateSide side;
  final String name;
  final bool kept;
  final Map<String, String> categories;
  final String timeZone;

  @override
  Widget build(BuildContext context) {
    final s = context.strings.duplicates;
    final committee = context.strings.committee;
    final cp = context.cp;
    final muted = cp.type.bodyMedium.copyWith(color: cp.colors.textMuted);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final sent = side.submittedAt;
    return CpCard(
      padding: EdgeInsets.all(cp.space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: cp.space.sm,
        children: [
          Text(
            name,
            style: cp.type.titleMedium.copyWith(color: cp.colors.text),
          ),
          Wrap(
            spacing: cp.space.sm,
            runSpacing: cp.space.xs,
            children: [
              RegistrationStatusTag(status: side.status),
              if (kept)
                CpTag(
                  key: Key('$_k.kept.${side.registrationId}'),
                  label: s.kept,
                  icon: CpIcons.statusDone,
                ),
            ],
          ),
          if (side.contactName.isNotEmpty)
            Text(s.contactLine(side.contactName), style: muted),
          if (sent != null)
            Text(
              committee.sentOn(
                DateFormat.yMMMd(
                  locale,
                ).add_jm().format(inEventZone(sent, timeZone)),
              ),
              style: muted,
            ),
          for (final p in side.people)
            Text(
              [
                p.name.isEmpty ? context.strings.links.unnamed : p.name,
                ?categories[p.categoryId],
              ].join(' · '),
              style: cp.type.bodyMedium.copyWith(color: cp.colors.text),
            ),
        ],
      ),
    );
  }
}
