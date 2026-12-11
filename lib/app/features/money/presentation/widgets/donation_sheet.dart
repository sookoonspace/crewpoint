import 'dart:developer';
import 'dart:math' as math;

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/money/domain/money_format.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/money/presentation/widgets/donation_choice.dart';

/// Changes, removes or adds to the donation still to send, from My
/// registration (Spec #321 Req 29, 29b; #331), through
/// `MemberCalls.setDonation`, with the optional, never pre-ticked help with
/// processing fees. Needs a connection; never queued. Pops true once
/// saved.
class DonationSheet extends ConsumerStatefulWidget {
  const DonationSheet({
    super.key,
    required this.keyPrefix,
    required this.slug,
    required this.money,
  });

  final String keyPrefix;
  final String slug;
  final MyMoney money;

  @override
  ConsumerState<DonationSheet> createState() => _DonationSheetState();
}

class _DonationSheetState extends ConsumerState<DonationSheet> {
  int? _amount;
  bool _other = false;
  bool _help = false;
  bool _tried = false;
  bool _busy = false;
  String? _error;

  bool get _invalid =>
      _other && (_amount == null || _amount! <= 0 || _amount! > maxDonation);

  /// Help with processing fees on the fee still due and this donation.
  int get _offer => widget.money.processingHelpOffered
      ? processingHelpFor(
          math.max(0, widget.money.balanceDue) + math.max(0, _amount ?? 0),
        )
      : 0;

  Future<void> _save() async {
    setState(() => _tried = true);
    if (_amount == null || _invalid) return;
    final s = context.strings.money;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!await ref.read(connectivityProvider).isOnline()) {
        if (mounted) setState(() => _error = s.donationOffline);
        return;
      }
      await ref
          .read(memberCallsProvider)
          .setDonation(
            slug: widget.slug,
            amount: _amount!,
            processingHelp: _help && _offer > 0,
          );
      messenger.showSnackBar(SnackBar(content: Text(s.donationSaved)));
      navigator.pop(true);
    } on Object catch (e, st) {
      log('setDonation failed', error: e, stackTrace: st);
      final details = e is FirebaseFunctionsException ? e.details : null;
      final reason = details is Map ? details['reason'] : null;
      if (mounted) {
        setState(
          () => _error = switch (reason) {
            'donationOff' => s.donationOff,
            'paymentProcessing' => s.paymentFinishing,
            'wrongStatus' => s.wrongStatus,
            _ => s.donationFailed,
          },
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    final k = widget.keyPrefix;
    final m = widget.money;
    final offer = _offer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.lg,
      children: [
        Text(
          s.donationSheetHelp,
          style: cp.type.bodyMedium.copyWith(color: cp.colors.textMuted),
        ),
        DonationChoice(
          keyPrefix: k,
          currency: m.currency,
          suggested: m.donationBox.suggested,
          amount: _amount,
          other: _other,
          error: _tried && _invalid ? s.amountInvalid : null,
          onChanged: (amount, {required other}) => setState(() {
            _amount = amount;
            _other = other;
          }),
        ),
        if (_tried && _amount == null && !_other)
          Text(
            s.donationChoose,
            key: Key('$k.choose'),
            style: cp.type.bodyMedium.copyWith(color: cp.colors.overdue),
          ),
        if (offer > 0)
          MergeSemantics(
            child: InkWell(
              onTap: () => setState(() => _help = !_help),
              borderRadius: cp.radii.sm,
              child: Row(
                children: [
                  Checkbox(
                    key: Key('$k.processingHelp'),
                    value: _help,
                    onChanged: (v) => setState(() => _help = v ?? false),
                  ),
                  Expanded(
                    child: Text(
                      s.processingHelpOffer(formatMoney(offer, m.currency)),
                      style: cp.type.bodyLarge.copyWith(color: cp.colors.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (_error != null)
          Text(
            _error!,
            key: Key('$k.error'),
            style: cp.type.bodyMedium.copyWith(color: cp.colors.overdue),
          ),
        CpButton(
          key: Key('$k.save'),
          label: s.donationSave,
          icon: CpIcons.donation,
          busy: _busy,
          expand: true,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}
