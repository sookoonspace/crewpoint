import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/core/services/file_export_service.dart';
import 'package:crewpoint_app/app/core/widgets/content_max_width.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/event.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/role_views.dart'
    show AdminScaffold, NoAccessView;
import 'package:crewpoint_app/app/features/registration/application/rsvp_provider.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp_link_export.dart';
import 'package:crewpoint_app/app/features/registration/presentation/widgets/registration_status.dart';
import 'package:crewpoint_app/app/features/registration/presentation/widgets/rsvp_link_sheet.dart';

const _k = 'registration.links';

/// `registration/links` (Spec #233 Req 13b, 50; #253), for
/// `registrations.manage`: every group's personal link with its delivery
/// state (Not sent, Sent, Opened, Answered), filtered by state, with
/// "Create links for all invited groups", the invitation email to every
/// group not yet sent one, "Remind those who haven't answered" and the CSV
/// export. A row opens the group's link sheet to copy, share, show the QR
/// code or email it. CrewPoint sends no texts.
class RsvpLinksScreen extends ConsumerStatefulWidget {
  const RsvpLinksScreen({super.key, required this.event, this.initialState});

  final EventModel event;

  /// The state to show first (`?state=`), or every link.
  final RsvpDelivery? initialState;

  @override
  ConsumerState<RsvpLinksScreen> createState() => _RsvpLinksScreenState();
}

class _RsvpLinksScreenState extends ConsumerState<RsvpLinksScreen> {
  late RsvpDelivery? _state = widget.initialState;
  String? _busy;

  String get _eventId => widget.event.id;
  String get _group =>
      widget.event.wordsIn(context.languageCode).one('group').toLowerCase();

  void _refresh() => ref.invalidate(rsvpLinkListProvider(_eventId));

  /// Runs [action] with [name] busy, then refreshes the list and shows
  /// [done]'s message.
  Future<void> _run<T>(
    String name,
    Future<T> Function() action,
    String Function(T result) done,
  ) async {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final failed = context.strings.rsvp.linkFailed;
    setState(() => _busy = name);
    try {
      final result = await action();
      _refresh();
      messenger.showSnackBar(SnackBar(content: Text(done(result))));
    } on Object catch (e, st) {
      log('$name failed', error: e, stackTrace: st);
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<bool> _confirm(String key, String title, String body) async {
    final s = context.strings.rsvp;
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => CpDialog(
        title: title,
        message: body,
        actions: [
          CpButton.text(
            key: Key('$_k.$key.cancel'),
            label: s.linkCancel,
            onPressed: () => Navigator.of(dialog).pop(false),
          ),
          CpButton(
            key: Key('$_k.$key.confirm'),
            label: s.linksSend,
            onPressed: () => Navigator.of(dialog).pop(true),
          ),
        ],
      ),
    );
    return sure == true && mounted;
  }

  Future<void> _createAll() {
    final s = context.strings.rsvp;
    final calls = ref.read(memberCallsProvider);
    return _run(
      'createRsvpLinks',
      () => calls.createRsvpLinks(_eventId),
      (r) => s.linksCreated(r.created),
    );
  }

  Future<void> _emailAll() async {
    final s = context.strings.rsvp;
    if (!await _confirm(
      'emailAll',
      s.linksEmailAllTitle,
      s.linksEmailAllBody(_group),
    )) {
      return;
    }
    final calls = ref.read(memberCallsProvider);
    await _run(
      'sendRsvpInvitations',
      () => calls.sendRsvpInvitations(_eventId),
      s.linksSent,
    );
  }

  Future<void> _remind() async {
    final s = context.strings.rsvp;
    if (!await _confirm(
      'remind',
      s.linksRemindTitle,
      s.linksRemindBody(_group),
    )) {
      return;
    }
    final calls = ref.read(memberCallsProvider);
    await _run('remindRsvp', () => calls.remindRsvp(_eventId), s.linksSent);
  }

  Future<void> _export(List<RsvpLinkRow> rows) {
    final s = context.strings.rsvp;
    final csv = rsvpLinksCsv(rows, (
      group: widget.event.wordsIn(context.languageCode).one('group'),
      contact: s.csvContact,
      email: s.csvEmail,
      phone: s.csvPhone,
      link: s.csvLink,
      status: s.csvStatus,
      delivery: s.delivery,
    ));
    final exporter = ref.read(fileExporterProvider);
    return _run(
      'exportRsvpLinks',
      () => exporter.share(
        bytes: utf8.encode(csv),
        filename: buildExportFilename(
          eventTitle: widget.event.title,
          kind: 'personal-links',
          extension: 'csv',
          date: DateTime.now(),
        ),
        mimeType: 'text/csv',
      ),
      (_) => s.linksExported,
    );
  }

  Future<void> _open(RsvpLinkRow row) async {
    await RsvpLinkSheet.show(
      context,
      eventId: _eventId,
      groupId: row.groupId,
      groupWord: widget.event.wordsIn(context.languageCode).one('group'),
      eventTitle: widget.event.title,
    );
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.rsvp;
    final me = ref.watch(currentUserIdProvider) ?? '';
    if (!widget.event.can(me, 'registrations.manage')) {
      return AdminScaffold(title: s.linksTitle, body: const NoAccessView());
    }
    final list = ref.watch(rsvpLinkListProvider(_eventId));
    final Widget body = switch (list) {
      AsyncValue(hasValue: true, :final value) => _page(value!),
      AsyncValue(error: _?) => CpErrorState(
        key: const Key('$_k.error'),
        title: s.linkFailed,
        retryLabel: s.retry,
        retryKey: const Key('$_k.retry'),
        onRetry: _refresh,
      ),
      _ => CpLoadingState.rows(
        key: const Key('$_k.loading'),
        semanticLabel: s.loading,
      ),
    };
    return AdminScaffold(title: s.linksTitle, body: body);
  }

  Widget _page(RsvpLinkList list) {
    final s = context.strings.rsvp;
    final cp = context.cp;
    final groups = widget.event
        .wordsIn(context.languageCode)
        .other('group')
        .toLowerCase();
    final shown = list.only(_state);
    final muted = cp.type.bodyMedium.copyWith(color: cp.colors.textMuted);
    return ListView(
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
            spacing: cp.space.md,
            children: [
              if (list.withoutLink > 0) ...[
                Text(
                  s.linksWithout(list.withoutLink),
                  key: const Key('$_k.without'),
                  style: muted,
                ),
                CpButton(
                  key: const Key('$_k.createAll'),
                  label: s.linksCreateAll(groups),
                  icon: CpIcons.actionAdd,
                  expand: true,
                  busy: _busy == 'createRsvpLinks',
                  onPressed: _busy == null ? _createAll : null,
                ),
              ],
              if (list.groups.isNotEmpty)
                Wrap(
                  spacing: cp.space.sm,
                  runSpacing: cp.space.sm,
                  children: [
                    CpButton.secondary(
                      key: const Key('$_k.emailAll'),
                      label: s.linksEmailAll,
                      icon: CpIcons.authEmailField,
                      busy: _busy == 'sendRsvpInvitations',
                      onPressed: _busy == null ? _emailAll : null,
                    ),
                    CpButton.secondary(
                      key: const Key('$_k.remind'),
                      label: s.linksRemind,
                      icon: CpIcons.notifications,
                      busy: _busy == 'remindRsvp',
                      onPressed: _busy == null ? _remind : null,
                    ),
                    CpButton.secondary(
                      key: const Key('$_k.export'),
                      label: s.linksExport,
                      icon: CpIcons.importFile,
                      busy: _busy == 'exportRsvpLinks',
                      onPressed: _busy == null
                          ? () => _export(list.groups)
                          : null,
                    ),
                  ],
                ),
              if (list.groups.isNotEmpty) Text(s.linkNoSms, style: muted),
              if (list.groups.isNotEmpty)
                Wrap(
                  spacing: cp.space.sm,
                  runSpacing: cp.space.sm,
                  children: [
                    CpFilterChip(
                      key: const Key('$_k.filter.all'),
                      label: s.linksAll,
                      selected: _state == null,
                      onTap: () => setState(() => _state = null),
                    ),
                    for (final state in RsvpDelivery.values)
                      CpFilterChip(
                        key: Key('$_k.filter.${state.name}'),
                        label: '${s.delivery(state)} (${list.count(state)})',
                        selected: _state == state,
                        onTap: () => setState(
                          () => _state = _state == state ? null : state,
                        ),
                      ),
                  ],
                ),
              if (list.groups.isEmpty)
                CpEmptyState(
                  key: const Key('$_k.empty'),
                  icon: CpIcons.inviteQr,
                  title: s.linksEmpty,
                )
              else if (shown.isEmpty)
                Text(
                  s.linksNoneInState,
                  key: const Key('$_k.noneInState'),
                  style: muted,
                )
              else
                CpCard(
                  child: CpRowGroup(
                    children: [
                      for (final row in shown)
                        CpListRow(
                          key: Key('$_k.row.${row.groupId}'),
                          leading: RsvpDeliveryIcon(state: row.delivery),
                          title: row.groupName,
                          subtitle: [
                            s.delivery(row.delivery),
                            if (row.contactName.isNotEmpty)
                              row.contactName
                            else
                              s.linksNoContact,
                          ].join(' · '),
                          onTap: () => _open(row),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
