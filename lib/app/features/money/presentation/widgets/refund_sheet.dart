import 'dart:developer';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/money/domain/group_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_format.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart'
    show amountText, parseAmount;

const _k = 'registration.money.refundSheet';

/// What is wrong with a refund before it is sent, checked on the device as
/// the server does (#333).
enum RefundProblem { amount, tooMuch, cardTooMuch, donation, reference }

Set<RefundProblem> refundProblems({
  required GroupMoney money,
  required String method,
  required String amountText,
  required String donationText,
  required String reference,
}) {
  final amount = parseAmount(amountText);
  final donation = donationText.trim().isEmpty ? 0 : parseAmount(donationText);
  final problems = <RefundProblem>{};
  if (amount == null || amount <= 0) {
    problems.add(RefundProblem.amount);
  }
  if (donation == null ||
      donation < 0 ||
      donation > money.donationReceived ||
      (amount != null && donation > amount)) {
    problems.add(RefundProblem.donation);
  }
  if (amount != null && amount > 0 && donation != null && donation >= 0) {
    if (amount - donation > money.feeRefundable) {
      problems.add(RefundProblem.tooMuch);
    }
    if (method == 'card' && amount > money.cardRefundable) {
      problems.add(RefundProblem.cardTooMuch);
    }
  }
  if ((method == 'check' || method == 'zelle') && reference.trim().isEmpty) {
    problems.add(RefundProblem.reference);
  }
  return problems;
}

/// Refunds a group (Spec #321 Req 33, #333): full or part, by card to the
/// original card through Stripe, or recorded for cash, check or Zelle with
/// its reference. It comes off the fee unless some is taken from the
/// donation (L40). One idempotency key per sheet, so trying again never
/// refunds twice. Pops true once made.
class RefundSheet extends ConsumerStatefulWidget {
  const RefundSheet({super.key, required this.eventId, required this.money});

  final String eventId;
  final GroupMoney money;

  @override
  ConsumerState<RefundSheet> createState() => _RefundSheetState();
}

class _RefundSheetState extends ConsumerState<RefundSheet> {
  late final _amount = TextEditingController(
    text: _start > 0 ? amountText(_start) : '',
  );
  final _donation = TextEditingController();
  final _reference = TextEditingController();
  final _reason = TextEditingController();
  final _key = const Uuid().v4();
  late String _method = widget.money.cardRefundable > 0 ? 'card' : 'cash';
  bool _tried = false;
  bool _busy = false;
  String? _error;

  /// The open request's amount, else Refund due, never more than was paid.
  int get _start {
    final m = widget.money;
    final most = m.feeRefundable;
    return m.suggestedRefund.clamp(0, most < 0 ? 0 : most);
  }

  @override
  void dispose() {
    _amount.dispose();
    _donation.dispose();
    _reference.dispose();
    _reason.dispose();
    super.dispose();
  }

  Set<RefundProblem> get _problems => refundProblems(
    money: widget.money,
    method: _method,
    amountText: _amount.text,
    donationText: _donation.text,
    reference: _reference.text,
  );

  String _money(int cents) => formatMoney(cents, widget.money.currency);

  String _refusal(MoneyStrings s, Object e) {
    final details = e is FirebaseFunctionsException ? e.details : null;
    return switch (details is Map ? details['reason'] : null) {
      'tooMuch' || 'notPaid' => s.refundTooMuch,
      'cardTooMuch' => s.refundCardTooMuch,
      'refundInProgress' => s.refundInProgress,
      'stripeUnavailable' => s.refundStripe,
      _ => s.failed,
    };
  }

  Future<void> _save() async {
    setState(() => _tried = true);
    if (_problems.isNotEmpty) return;
    final s = context.strings.money;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? text(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    try {
      await ref
          .read(memberCallsProvider)
          .issueRefund(
            eventId: widget.eventId,
            registrationId: widget.money.registrationId,
            amount: parseAmount(_amount.text)!,
            method: _method,
            donationPart: parseAmount(_donation.text) ?? 0,
            reference: _method == 'card' ? null : text(_reference),
            reason: text(_reason),
            idempotencyKey: _key,
          );
      messenger.showSnackBar(SnackBar(content: Text(s.refundDone)));
      navigator.pop(true);
    } on Object catch (e, st) {
      log('issueRefund failed', error: e, stackTrace: st);
      if (mounted) setState(() => _error = _refusal(s, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    final m = widget.money;
    final problems = _tried ? _problems : const <RefundProblem>{};
    final amount = parseAmount(_amount.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.lg,
      children: [
        CpTextField(
          fieldKey: const Key('$_k.amount'),
          label: s.amount,
          controller: _amount,
          required: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          help: s.refundFeeHelp(
            _money(m.feeRefundable < 0 ? 0 : m.feeRefundable),
          ),
          error: problems.contains(RefundProblem.amount)
              ? s.amountInvalid
              : problems.contains(RefundProblem.tooMuch)
              ? s.refundTooMuch
              : problems.contains(RefundProblem.cardTooMuch)
              ? s.refundCardTooMuch
              : null,
          onChanged: (_) => setState(() {}),
        ),
        CpChoiceChips<String>(
          label: s.refundBy,
          choices: [
            if (m.cardRefundable > 0)
              CpChoice('card', s.refundCard, key: const Key('$_k.card')),
            CpChoice('cash', s.cash, key: const Key('$_k.cash')),
            CpChoice('check', s.check, key: const Key('$_k.check')),
            CpChoice('zelle', s.refundZelle, key: const Key('$_k.zelle')),
          ],
          selected: {_method},
          onChanged: (v) {
            if (v.isNotEmpty) setState(() => _method = v.first);
          },
        ),
        Text(
          _method == 'card'
              ? s.refundCardHelp(_money(m.cardRefundable))
              : s.refundOutside,
          key: const Key('$_k.methodHelp'),
          style: cp.type.bodyMedium.copyWith(color: cp.colors.textMuted),
        ),
        if (_method != 'card')
          CpTextField(
            fieldKey: const Key('$_k.reference'),
            label: switch (_method) {
              'check' => s.checkNumber,
              'zelle' => s.refundZelleReference,
              _ => s.reference,
            },
            required: _method != 'cash',
            controller: _reference,
            maxLength: 100,
            error: problems.contains(RefundProblem.reference)
                ? s.refundReferenceNeeded
                : null,
            onChanged: (_) => setState(() {}),
          ),
        if (m.donationReceived > 0)
          CpTextField(
            fieldKey: const Key('$_k.donation'),
            label: s.refundFromDonation,
            help: s.refundFromDonationHelp(_money(m.donationReceived)),
            controller: _donation,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            error: problems.contains(RefundProblem.donation)
                ? s.amountInvalid
                : null,
            onChanged: (_) => setState(() {}),
          ),
        CpTextField(
          fieldKey: const Key('$_k.reason'),
          label: s.refundReason,
          controller: _reason,
          maxLength: 200,
        ),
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
        CpButton(
          key: const Key('$_k.save'),
          label: s
              .refundSave(amount != null && amount > 0 ? _money(amount) : '')
              .trim(),
          icon: CpIcons.paymentRefunded,
          busy: _busy,
          expand: true,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}
