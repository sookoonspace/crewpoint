import 'dart:developer';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/format/event_time.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/phone.dart';
import 'package:crewpoint_app/app/features/registration/domain/my_registration.dart';

const _k = 'registration.mine';

/// The group's linked adults on "my registration" (Spec #233 Req 43-46;
/// #251): who is linked, with the contact tagged; for the contact, Make
/// contact and Remove on each other adult, both confirmed; and, for every
/// adult who may be invited, Invite or Resend with the invite's state.
/// [onChanged] reloads the registration after a change.
class GroupAdultsSection extends ConsumerWidget {
  const GroupAdultsSection({
    super.key,
    required this.slug,
    required this.view,
    required this.onChanged,
  });

  final String slug;
  final MyRegistrationView view;
  final VoidCallback onChanged;

  Future<void> _act(
    BuildContext context,
    WidgetRef ref,
    LinkedAdult adult, {
    required bool remove,
  }) async {
    final s = context.strings.myRegistration;
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => CpDialog(
        title: remove
            ? s.removeTitle(adult.name)
            : s.makeContactTitle(adult.name),
        message: remove ? s.removeBody : s.makeContactBody,
        actions: [
          CpButton.text(
            key: const Key('$_k.adult.cancel'),
            label: s.cancelAction,
            onPressed: () => Navigator.of(dialog).pop(false),
          ),
          if (remove)
            CpButton.destructive(
              key: const Key('$_k.adult.removeConfirm'),
              label: s.removeAdult,
              onPressed: () => Navigator.of(dialog).pop(true),
            )
          else
            CpButton(
              key: const Key('$_k.adult.makeContactConfirm'),
              label: s.makeContact,
              onPressed: () => Navigator.of(dialog).pop(true),
            ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final calls = ref.read(memberCallsProvider);
    try {
      if (remove) {
        await calls.removeGroupAdult(slug: slug, uid: adult.uid);
      } else {
        await calls.handOverContact(slug: slug, uid: adult.uid);
      }
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              remove
                  ? s.adultRemoved(adult.name)
                  : s.contactChanged(adult.name),
            ),
          ),
        );
    } on FirebaseFunctionsException catch (e, st) {
      log('group adult change failed', error: e, stackTrace: st);
      final reason = (e.details as Map?)?['reason'];
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              reason == 'closed' ? s.changeClosed : s.adultActionFailed,
            ),
          ),
        );
    } on Object catch (e, st) {
      log('group adult change failed', error: e, stackTrace: st);
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(s.adultActionFailed)));
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.strings.myRegistration;
    final cp = context.cp;
    final r = view.registration!;
    final group = view.wordsIn(context.languageCode).one('group').toLowerCase();
    final locale = Localizations.localeOf(context).toLanguageTag();
    final invitable = [
      for (final p in r.people)
        if (p.invitable && p.id.isNotEmpty) p,
    ];
    final muted = cp.type.bodyMedium.copyWith(color: cp.colors.textMuted);
    return Column(
      key: const Key('$_k.adults'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.md,
      children: [
        CpSectionHeader(title: s.adultsHeading),
        Text(s.adultsHelp(group), style: muted),
        if (r.adults.isNotEmpty)
          CpCard(
            child: LayoutBuilder(
              builder: (context, box) {
                // Narrow, the Contact tag goes under the name (Req 71).
                final scale = MediaQuery.textScalerOf(context).scale(1);
                final narrow = box.maxWidth / scale < 260;
                return CpRowGroup(
                  children: [
                    for (final a in r.adults)
                      CpListRow(
                        key: Key('$_k.adult.${a.uid}'),
                        leading: CpAvatar(name: a.name),
                        title: a.you ? s.you(a.name) : a.name,
                        subtitle: narrow && a.contact ? s.contactTag : null,
                        trailing: a.contact
                            ? narrow
                                  ? null
                                  : CpTag(
                                      key: Key('$_k.adult.${a.uid}.contact'),
                                      label: s.contactTag,
                                      icon: CpIcons.owner,
                                      tone: CpTagTone.accent,
                                    )
                            // Only the contact changes who is linked (Req 46).
                            : r.isContact
                            ? _AdultMenu(
                                adult: a,
                                onSelected: (remove) =>
                                    _act(context, ref, a, remove: remove),
                              )
                            : null,
                      ),
                  ],
                );
              },
            ),
          ),
        if (invitable.isNotEmpty) ...[
          CpSectionHeader(title: s.inviteHeading),
          Text(s.inviteHelp(group), style: muted),
          CpCard(
            child: LayoutBuilder(
              builder: (context, box) {
                final scale = MediaQuery.textScalerOf(context).scale(1);
                final narrow = box.maxWidth / scale < 260;
                return CpRowGroup(
                  children: [
                    for (final p in invitable)
                      _InviteRow(
                        key: Key('$_k.invite.${p.id}'),
                        person: p,
                        narrow: narrow,
                        subtitle: switch (p.invite) {
                          null => s.notInvited,
                          final i when i.expired => s.inviteExpiredLine,
                          final i => s.invitedTo(
                            i.sentTo,
                            i.expiresAt == null
                                ? ''
                                : DateFormat.yMMMd(locale).format(
                                    inEventZone(i.expiresAt!, view.timeZone),
                                  ),
                          ),
                        },
                        onInvite: () async {
                          final sent = await showCpSheet<bool>(
                            context: context,
                            title: s.inviteTitle(p.name),
                            builder: (_) => InviteAdultSheet(
                              slug: slug,
                              view: view,
                              person: p,
                            ),
                          );
                          if (sent == true) onChanged();
                        },
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

/// Make contact and Remove for one linked adult, for the contact.
class _AdultMenu extends StatelessWidget {
  const _AdultMenu({required this.adult, required this.onSelected});

  final LinkedAdult adult;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    final s = context.strings.myRegistration;
    final cp = context.cp;
    return PopupMenuButton<bool>(
      key: Key('$_k.adult.${adult.uid}.menu'),
      tooltip: s.adultOptions(adult.name),
      icon: Icon(
        CpIcons.actionMore,
        size: cp.sizes.iconMd,
        color: cp.colors.textMuted,
      ),
      onSelected: onSelected,
      itemBuilder: (_) => [
        PopupMenuItem(
          key: Key('$_k.adult.${adult.uid}.makeContact'),
          value: false,
          child: Text(s.makeContact),
        ),
        PopupMenuItem(
          key: Key('$_k.adult.${adult.uid}.remove'),
          value: true,
          child: Text(s.removeAdult),
        ),
      ],
    );
  }
}

/// One adult who may be invited: the invite's state as an icon and
/// colour with words, and Invite or Resend, beside the name or, narrow,
/// under it (Req 71).
class _InviteRow extends StatelessWidget {
  const _InviteRow({
    super.key,
    required this.person,
    required this.subtitle,
    required this.narrow,
    required this.onInvite,
  });

  final MyPerson person;
  final String subtitle;
  final bool narrow;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final s = context.strings.myRegistration;
    final cp = context.cp;
    final invite = person.invite;
    final icon = Icon(
      invite == null
          ? CpIcons.memberAdd
          : invite.expired
          ? CpIcons.statusError
          : CpIcons.statusDue,
      size: cp.sizes.iconMd,
      color: invite == null
          ? cp.colors.textMuted
          : invite.expired
          ? cp.colors.overdue
          : cp.colors.due,
    );
    final button = CpButton.text(
      key: Key('$_k.invite.${person.id}.open'),
      label: invite == null ? s.invite : s.resend,
      onPressed: onInvite,
    );
    if (!narrow) {
      return CpListRow(
        leading: icon,
        title: person.name,
        subtitle: subtitle,
        trailing: button,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CpListRow(leading: icon, title: person.name, subtitle: subtitle),
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: cp.space.lg,
            end: cp.space.lg,
            bottom: cp.space.sm,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: button,
          ),
        ),
      ],
    );
  }
}

/// Inviting one adult (#251): by email, which CrewPoint sends, or by
/// phone, whose link the inviter shares from their own phone through
/// `IShareSheet`, since CrewPoint sends no texts. A resend replaces the
/// person's earlier invite. Pops true once sent.
class InviteAdultSheet extends ConsumerStatefulWidget {
  const InviteAdultSheet({
    super.key,
    required this.slug,
    required this.view,
    required this.person,
  });

  final String slug;
  final MyRegistrationView view;
  final MyPerson person;

  @override
  ConsumerState<InviteAdultSheet> createState() => _InviteAdultSheetState();
}

class _InviteAdultSheetState extends ConsumerState<InviteAdultSheet> {
  late bool _byPhone = widget.person.invite?.byPhone ?? false;
  late final _email = TextEditingController(
    text: widget.person.invite?.byPhone == false
        ? widget.person.invite!.sentTo
        : '',
  );
  late final _phone = TextEditingController(
    text: widget.person.invite?.byPhone == true
        ? widget.person.invite!.sentTo
        : '',
  );
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  String _reasonText(Object? reason) {
    final s = context.strings.myRegistration;
    return switch (reason) {
      'invalidEmail' => s.invalidEmail,
      'invalidPhone' => s.invalidPhone,
      'alreadyLinked' => s.alreadyLinked,
      'notAdult' => s.notAdult,
      'closed' || 'notRegistered' || 'notInGroup' => s.changeClosed,
      _ => s.inviteFailed,
    };
  }

  Future<void> _send() async {
    final s = context.strings.myRegistration;
    final email = _email.text.trim();
    final phone = _phone.text.trim();
    // Checked here first, as the server checks again.
    if (!_byPhone && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = s.invalidEmail);
      return;
    }
    final e164 = _byPhone
        ? normalisePhone(phone, countryForTimeZone(widget.view.timeZone))
        : null;
    if (_byPhone && e164 == null) {
      setState(() => _error = s.invalidPhone);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final sent = await ref
          .read(memberCallsProvider)
          .inviteGroupAdult(
            slug: widget.slug,
            participantId: widget.person.id,
            email: _byPhone ? null : email,
            phone: e164,
          );
      if (_byPhone) {
        await ref
            .read(shareSheetProvider)
            .share(
              text: s.inviteShareText(widget.view.title, sent.link),
              subject: widget.view.title,
            );
      }
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(_byPhone ? s.inviteShared : s.inviteSent(email)),
          ),
        );
      navigator.pop(true);
    } on FirebaseFunctionsException catch (e, st) {
      final reason = (e.details as Map?)?['reason'];
      if (reason == null) {
        log('inviteGroupAdult failed', error: e, stackTrace: st);
      }
      if (mounted) setState(() => _error = _reasonText(reason));
    } on Object catch (e, st) {
      log('inviteGroupAdult failed', error: e, stackTrace: st);
      if (mounted) setState(() => _error = s.inviteFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.myRegistration;
    final cp = context.cp;
    return Column(
      key: const Key('$_k.inviteSheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.md,
      children: [
        CpSegmented<bool>(
          key: const Key('$_k.inviteSheet.method'),
          choices: [
            CpChoice(
              false,
              s.byEmail,
              key: const Key('$_k.inviteSheet.byEmail'),
            ),
            CpChoice(
              true,
              s.byPhone,
              key: const Key('$_k.inviteSheet.byPhone'),
            ),
          ],
          selected: _byPhone,
          onChanged: _busy
              ? null
              : (v) => setState(() {
                  _byPhone = v;
                  _error = null;
                }),
        ),
        if (_byPhone)
          CpTextField(
            key: const Key('$_k.inviteSheet.phone'),
            label: s.invitePhone,
            controller: _phone,
            keyboardType: TextInputType.phone,
            help: s.invitePhoneHelp,
            error: _error,
            labelIcon: CpIcons.authPhone,
            onSubmitted: (_) => _send(),
          )
        else
          CpTextField(
            key: const Key('$_k.inviteSheet.email'),
            label: s.inviteEmail,
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            help: s.inviteEmailHelp,
            error: _error,
            labelIcon: CpIcons.authEmailField,
            onSubmitted: (_) => _send(),
          ),
        CpButton(
          key: const Key('$_k.inviteSheet.send'),
          label: _byPhone ? s.shareInvite : s.sendInvite,
          icon: _byPhone ? CpIcons.actionShare : CpIcons.actionSend,
          busy: _busy,
          expand: true,
          onPressed: _busy ? null : _send,
        ),
      ],
    );
  }
}
