import 'dart:developer';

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
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';

/// Paying by card (Spec #321 Req 16, 16a, 17; L9; #330): "Pay $300 now"
/// and, with part payments, "Pay another amount", which open Stripe's page
/// through [IPaymentService]. Its states: offline (never queued), busy
/// while the page opens (further taps do nothing), a failure inline with
/// Try again, "Card payments aren't available right now" when the event's
/// Stripe account is not Ready, and "Payment processing…" while a page is
/// open, adding after 5 minutes that the card company has not confirmed.
/// Keys start with [keyPrefix]. Calls [onOpened] once a page opens.
class PayCard extends ConsumerStatefulWidget {
  const PayCard({
    super.key,
    required this.keyPrefix,
    required this.slug,
    required this.currency,
    required this.amountToPay,
    required this.cardReady,
    this.partPayments = false,
    this.partMinimum = 0,
    this.processingSince,
    this.onOpened,
  });

  final String keyPrefix;
  final String slug;
  final String currency;
  final int amountToPay;

  /// Card offered and the event's Stripe account Ready; otherwise the card
  /// is shown as not available right now.
  final bool cardReady;
  final bool partPayments;
  final int partMinimum;

  /// When the open payment page was opened, or null with none.
  final DateTime? processingSince;
  final VoidCallback? onOpened;

  @override
  ConsumerState<PayCard> createState() => _PayCardState();
}

enum _Problem { offline, failed }

class _PayCardState extends ConsumerState<PayCard> {
  bool _busy = false;
  _Problem? _problem;
  String? _message;

  /// The amount last tried, for Try again; null is the Amount to pay.
  int? _lastAmount;

  String _reasonText(Object e) {
    final s = context.strings.money;
    final details = e is FirebaseFunctionsException ? e.details : null;
    return switch (details is Map ? details['reason'] : null) {
      'cardUnavailable' => s.cardUnavailable,
      'nothingDue' => s.payNothingDue,
      'paymentProcessing' => s.paymentFinishing,
      'wrongStatus' => s.wrongStatus,
      _ => s.payFailed,
    };
  }

  Future<void> _pay(int? amount) async {
    if (_busy) return;
    final s = context.strings.money;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _problem = null;
      _message = null;
      _lastAmount = amount;
    });
    try {
      if (!await ref.read(connectivityProvider).isOnline()) {
        if (mounted) setState(() => _problem = _Problem.offline);
        return;
      }
      final payments = ref.read(paymentServiceProvider);
      final page = await ref
          .read(memberCallsProvider)
          .startCheckout(
            slug: widget.slug,
            amount: amount,
            returnTo: payments.returnTo,
          );
      if (!await payments.open(Uri.parse(page.url))) {
        throw StateError('The payment page did not open');
      }
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(s.payOpened)));
      widget.onOpened?.call();
    } on Object catch (e, st) {
      log('startCheckout failed', error: e, stackTrace: st);
      if (mounted) {
        setState(() {
          _problem = _Problem.failed;
          _message = _reasonText(e);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _payOther() async {
    final s = context.strings.money;
    final amount = await showCpSheet<int>(
      context: context,
      title: s.payOther,
      builder: (_) => PayAmountSheet(
        keyPrefix: '${widget.keyPrefix}.other',
        currency: widget.currency,
        amountToPay: widget.amountToPay,
        minimum: widget.partMinimum,
      ),
    );
    if (amount != null && mounted) await _pay(amount);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    final k = widget.keyPrefix;
    final muted = cp.type.bodyMedium.copyWith(color: cp.colors.textMuted);
    Widget line(Key key, IconData icon, Color color, String text) => Semantics(
      liveRegion: true,
      child: Row(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: cp.space.sm,
        children: [
          Icon(icon, size: cp.sizes.iconMd, color: color),
          Expanded(
            child: Text(text, style: cp.type.bodyMedium.copyWith(color: color)),
          ),
        ],
      ),
    );

    final since = widget.processingSince;
    final now =
        ref.watch(minuteProvider).value ?? ref.read(clockProvider).now();
    final waitingLong =
        since != null && now.difference(since) >= stillWaitingAfter;
    final amount = formatMoney(widget.amountToPay, widget.currency);
    return CpCard(
      key: Key(k),
      padding: EdgeInsets.all(cp.space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: cp.space.md,
        children: [
          Text(
            s.cardHeading,
            style: cp.type.titleMedium.copyWith(color: cp.colors.text),
          ),
          if (!widget.cardReady)
            line(
              Key('$k.unavailable'),
              CpIcons.statusInfo,
              cp.colors.textMuted,
              s.cardUnavailable,
            )
          else ...[
            Text(s.cardHelp, style: muted),
            if (since != null) ...[
              line(
                Key('$k.processing'),
                CpIcons.statusDoing,
                cp.colors.due,
                s.processing,
              ),
              if (waitingLong)
                Text(s.stillWaiting, key: Key('$k.stillWaiting'), style: muted),
            ],
            if (_problem == _Problem.offline)
              line(
                Key('$k.offline'),
                CpIcons.cloudOff,
                cp.colors.overdue,
                s.payOffline,
              ),
            if (_problem == _Problem.failed) ...[
              line(
                Key('$k.error'),
                CpIcons.statusOverdue,
                cp.colors.overdue,
                _message ?? s.payFailed,
              ),
              CpButton.secondary(
                key: Key('$k.retry'),
                label: s.payRetry,
                expand: true,
                onPressed: _busy ? null : () => _pay(_lastAmount),
              ),
            ],
            CpButton(
              key: Key('$k.pay'),
              label: s.payNow(amount),
              icon: CpIcons.paymentRecord,
              busy: _busy,
              expand: true,
              onPressed: _busy ? null : () => _pay(null),
            ),
            if (widget.partPayments && widget.amountToPay > widget.partMinimum)
              CpButton.text(
                key: Key('$k.other'),
                label: s.payOther,
                onPressed: _busy ? null : _payOther,
              ),
          ],
        ],
      ),
    );
  }
}

/// "Pay another amount" (Req 17): an amount from the minimum up to the
/// Amount to pay (the whole remainder always allowed), checked beside the
/// field. Pops the amount in cents.
class PayAmountSheet extends StatefulWidget {
  const PayAmountSheet({
    super.key,
    required this.keyPrefix,
    required this.currency,
    required this.amountToPay,
    required this.minimum,
  });

  final String keyPrefix;
  final String currency;
  final int amountToPay;
  final int minimum;

  @override
  State<PayAmountSheet> createState() => _PayAmountSheetState();
}

class _PayAmountSheetState extends State<PayAmountSheet> {
  late final _amount = TextEditingController(
    text: amountText(widget.minimum > 0 ? widget.minimum : widget.amountToPay),
  );
  bool _tried = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  PayAmountProblem? get _problem => payAmountProblem(
    amountText: _amount.text,
    amountToPay: widget.amountToPay,
    minimum: widget.minimum,
  );

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    String money(int cents) => formatMoney(cents, widget.currency);
    final problem = _tried ? _problem : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.lg,
      children: [
        CpTextField(
          fieldKey: Key('${widget.keyPrefix}.amount'),
          label: s.payAmountLabel,
          help: s.payAmountHelp(
            money(widget.minimum),
            money(widget.amountToPay),
          ),
          controller: _amount,
          required: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: switch (problem) {
            PayAmountProblem.invalid => s.amountInvalid,
            PayAmountProblem.tooMuch => s.payAmountTooMuch(
              money(widget.amountToPay),
            ),
            PayAmountProblem.belowMinimum => s.payAmountTooSmall(
              money(widget.minimum),
            ),
            null => null,
          },
          onChanged: (_) => setState(() {}),
        ),
        CpButton(
          key: Key('${widget.keyPrefix}.continue'),
          label: s.payContinue,
          icon: CpIcons.paymentRecord,
          expand: true,
          onPressed: () {
            setState(() => _tried = true);
            if (_problem == null) {
              Navigator.of(context).pop(parseAmount(_amount.text));
            }
          },
        ),
      ],
    );
  }
}
