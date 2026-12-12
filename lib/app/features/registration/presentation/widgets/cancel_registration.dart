import 'dart:developer';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_format.dart';

const _k = 'registration.mine.cancelSheet';

/// The family cancels their own registration (Spec #233 Req 32a; Spec #321
/// Req 32; #333): what cancelling does, and with money paid the refund the
/// policy gives (nothing comes back on its own; donations stay), then
/// Cancel registration. Needs a connection. Pops true once cancelled.
class CancelRegistrationSheet extends ConsumerStatefulWidget {
  const CancelRegistrationSheet({super.key, required this.slug, this.money});

  final String slug;
  final MyMoney? money;

  @override
  ConsumerState<CancelRegistrationSheet> createState() =>
      _CancelRegistrationState();
}

class _CancelRegistrationState extends ConsumerState<CancelRegistrationSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _cancel() async {
    final s = context.strings.myRegistration;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      if (!await ref.read(connectivityProvider).isOnline()) {
        error = s.cancelOffline;
      } else {
        await ref.read(memberCallsProvider).cancelMyRegistration(widget.slug);
        messenger.showSnackBar(SnackBar(content: Text(s.cancelDone)));
        navigator.pop(true);
        return;
      }
    } on FirebaseFunctionsException catch (e, st) {
      log('cancelRegistration refused', error: e, stackTrace: st);
      final details = e.details;
      error = switch (details is Map ? details['reason'] : null) {
        'closed' => s.cancelClosed,
        // Already cancelled elsewhere: the page shows it once reloaded.
        'alreadyCancelled' => s.cancelDone,
        _ => s.cancelFailed,
      };
    } on Object catch (e, st) {
      log('cancelRegistration failed', error: e, stackTrace: st);
      error = s.cancelFailed;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.myRegistration;
    final cp = context.cp;
    final m = widget.money;
    final refund = m?.cancelRefund;
    final text = cp.type.bodyLarge.copyWith(color: cp.colors.text);
    final muted = cp.type.bodyMedium.copyWith(color: cp.colors.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.lg,
      children: [
        Text(s.cancelBody, style: text),
        // The refund line (Req 32): what the policy gives back now.
        if (m != null && refund != null)
          Text(
            refund > 0
                ? s.cancelRefund(formatMoney(refund, m.currency))
                : s.cancelNoRefund,
            key: const Key('$_k.refund'),
            style: text,
          ),
        if (m != null && m.donationReceived > 0)
          Text(s.cancelDonation, key: const Key('$_k.donation'), style: muted),
        if (_error != null)
          Row(
            spacing: cp.space.xs,
            children: [
              Icon(
                CpIcons.statusOverdue,
                size: cp.sizes.iconSm,
                color: cp.colors.overdue,
              ),
              Expanded(
                child: Text(
                  _error!,
                  key: const Key('$_k.error'),
                  style: cp.type.bodyMedium.copyWith(color: cp.colors.overdue),
                ),
              ),
            ],
          ),
        CpButton.destructive(
          key: const Key('$_k.confirm'),
          label: s.cancelConfirm,
          busy: _busy,
          expand: true,
          onPressed: _busy ? null : _cancel,
        ),
        CpButton.secondary(
          key: const Key('$_k.keep'),
          label: s.cancelKeep,
          expand: true,
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
