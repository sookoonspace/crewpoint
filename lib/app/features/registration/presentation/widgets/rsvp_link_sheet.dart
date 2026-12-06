import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/registration/application/rsvp_provider.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart';

const _k = 'rsvp.link';

/// A group's personal RSVP link (Spec #233 Req 13, 49; #252), for
/// `registrations.manage`: make one, copy it, replace it (the old one stops
/// at once) or turn it off, see whether it was opened or answered, and set
/// how many extra guests the group may bring.
class RsvpLinkSheet extends ConsumerStatefulWidget {
  const RsvpLinkSheet({
    super.key,
    required this.eventId,
    required this.groupId,
    required this.groupWord,
  });

  final String eventId;
  final String groupId;

  /// The event's word for a group (`event.words.one('group')`).
  final String groupWord;

  static Future<void> show(
    BuildContext context, {
    required String eventId,
    required String groupId,
    required String groupWord,
  }) => showCpSheet<void>(
    context: context,
    title: context.strings.rsvp.linkTitle,
    builder: (_) =>
        RsvpLinkSheet(eventId: eventId, groupId: groupId, groupWord: groupWord),
  );

  @override
  ConsumerState<RsvpLinkSheet> createState() => _RsvpLinkSheetState();
}

class _RsvpLinkSheetState extends ConsumerState<RsvpLinkSheet> {
  RsvpLinkState? _state;
  bool _busy = false;

  ({String eventId, String groupId}) get _key =>
      (eventId: widget.eventId, groupId: widget.groupId);

  Future<bool> _confirm(String title, String body, String action) async {
    final strings = context.strings.rsvp;
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => CpDialog(
        title: title,
        message: body,
        actions: [
          CpButton.text(
            key: const Key('$_k.confirm.cancel'),
            label: strings.linkCancel,
            onPressed: () => Navigator.of(dialog).pop(false),
          ),
          CpButton.destructive(
            key: const Key('$_k.confirm.ok'),
            label: action,
            onPressed: () => Navigator.of(dialog).pop(true),
          ),
        ],
      ),
    );
    return sure == true;
  }

  Future<void> _act(RsvpLinkAction action, {int? extraGuests}) async {
    final strings = context.strings.rsvp;
    if (action == RsvpLinkAction.replace &&
        !await _confirm(
          strings.linkReplaceTitle,
          strings.linkReplaceBody,
          strings.linkReplace,
        )) {
      return;
    }
    if (action == RsvpLinkAction.turnOff &&
        !await _confirm(
          strings.linkTurnOffTitle,
          strings.linkTurnOffBody,
          strings.linkTurnOff,
        )) {
      return;
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    setState(() => _busy = true);
    try {
      final next = await ref
          .read(memberCallsProvider)
          .manageRsvpLink(
            eventId: widget.eventId,
            groupId: widget.groupId,
            action: action,
            extraGuests: extraGuests,
          );
      if (mounted) setState(() => _state = next);
    } on FirebaseFunctionsException catch (e) {
      final details = e.details;
      final reason = details is Map ? details['reason'] : null;
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (reason) {
            'noPeople' => strings.linkNoPeople,
            'registered' => strings.linkRegistered,
            _ => strings.linkFailed,
          }),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(strings.linkFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickExtraGuests(RsvpLinkState state) async {
    final strings = context.strings.rsvp;
    final picked = await showCpSheet<int>(
      context: context,
      title: strings.linkExtraGuests,
      builder: (sheet) => CpRowGroup(
        children: [
          CpListRow(
            key: const Key('$_k.extraGuests.event'),
            title: strings.linkEventNumber(state.defaultExtraGuests),
            selected: state.extraGuests == null,
            trailing: state.extraGuests == null
                ? const Icon(CpIcons.check)
                : const SizedBox.shrink(),
            onTap: () => Navigator.of(sheet).pop(-1),
          ),
          for (var n = 0; n <= 20; n++)
            CpListRow(
              key: Key('$_k.extraGuests.$n'),
              title: '$n',
              selected: state.extraGuests == n,
              trailing: state.extraGuests == n
                  ? const Icon(CpIcons.check)
                  : const SizedBox.shrink(),
              onTap: () => Navigator.of(sheet).pop(n),
            ),
        ],
      ),
    );
    if (picked == null) return;
    await _act(
      RsvpLinkAction.setExtraGuests,
      extraGuests: picked < 0 ? null : picked,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.rsvp;
    final cp = context.cp;
    final loaded = ref.watch(rsvpLinkProvider(_key));
    final state = _state ?? loaded.value;
    if (state == null) {
      return loaded.hasError
          ? CpErrorState(
              key: const Key('$_k.error'),
              title: strings.linkFailed,
              retryLabel: strings.retry,
              retryKey: const Key('$_k.retry'),
              onRetry: () => ref.invalidate(rsvpLinkProvider(_key)),
            )
          : CpLoadingState.rows(
              key: const Key('$_k.loading'),
              semanticLabel: strings.loading,
            );
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    String day(DateTime d) => DateFormat.yMMMd(locale).format(d.toLocal());
    final delivery = state.answeredAt != null
        ? strings.linkAnswered(day(state.answeredAt!))
        : state.openedAt != null
        ? strings.linkOpened(day(state.openedAt!))
        : strings.linkNotOpened;
    final link = state.link;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.md,
      children: [
        Text(
          strings.linkHelp(widget.groupWord.toLowerCase()),
          style: cp.type.bodyMedium,
        ),
        if (!state.active || link == null) ...[
          Text(
            strings.linkNone,
            key: const Key('$_k.none'),
            style: cp.type.titleSmall,
          ),
          CpButton(
            key: const Key('$_k.create'),
            label: strings.linkCreate,
            icon: CpIcons.actionAdd,
            busy: _busy,
            expand: true,
            onPressed: _busy ? null : () => _act(RsvpLinkAction.create),
          ),
        ] else ...[
          CpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: cp.space.xs,
              children: [
                SelectableText(
                  link,
                  key: const Key('$_k.url'),
                  style: cp.type.bodyMedium,
                ),
                Row(
                  spacing: cp.space.xs,
                  children: [
                    Icon(
                      state.answeredAt != null
                          ? CpIcons.statusDone
                          : CpIcons.circleOutlined,
                      size: cp.sizes.iconSm,
                      color: state.answeredAt != null
                          ? cp.colors.done
                          : cp.colors.textMuted,
                    ),
                    Expanded(
                      child: Text(
                        delivery,
                        key: const Key('$_k.delivery'),
                        style: cp.type.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Wrap(
            spacing: cp.space.sm,
            runSpacing: cp.space.sm,
            children: [
              CpButton.secondary(
                key: const Key('$_k.copy'),
                label: strings.linkCopy,
                icon: CpIcons.actionCopy,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: link));
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(strings.linkCopied)));
                },
              ),
              CpButton.secondary(
                key: const Key('$_k.replace'),
                label: strings.linkReplace,
                icon: CpIcons.actionRetry,
                onPressed: _busy ? null : () => _act(RsvpLinkAction.replace),
              ),
              CpButton.destructive(
                key: const Key('$_k.turnOff'),
                label: strings.linkTurnOff,
                icon: CpIcons.inviteOff,
                onPressed: _busy ? null : () => _act(RsvpLinkAction.turnOff),
              ),
            ],
          ),
          CpRowGroup(
            children: [
              CpListRow(
                key: const Key('$_k.extraGuests'),
                title: strings.linkExtraGuests,
                subtitle: state.extraGuests == null
                    ? strings.linkEventNumber(state.defaultExtraGuests)
                    : '${state.extraGuests}',
                trailing: const Icon(CpIcons.chevronRight),
                onTap: _busy ? null : () => _pickExtraGuests(state),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
