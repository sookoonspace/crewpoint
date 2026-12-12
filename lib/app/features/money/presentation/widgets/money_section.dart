import 'dart:developer';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/format/event_time.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/event.dart';
import 'package:crewpoint_app/app/features/money/domain/group_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_format.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart'
    show parseAmount;
import 'package:crewpoint_app/app/features/money/presentation/widgets/receipt_download.dart';
import 'package:crewpoint_app/app/features/money/presentation/widgets/refund_sheet.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart'
    show RefundRequestStatus, RefundSuggestion;
import 'package:crewpoint_app/app/features/money/presentation/widgets/payment_status.dart';
import 'package:crewpoint_app/app/features/money/presentation/widgets/report_review.dart';
import 'package:crewpoint_app/app/features/schedule/domain/models/session.dart';

const _k = 'registration.money';

/// What a refusal from a finance call says.
String _refusal(MoneyStrings s, Object e) {
  final details = e is FirebaseFunctionsException ? e.details : null;
  return switch (details is Map ? details['reason'] : null) {
    'notPriced' => s.notPriced,
    'wrongStatus' => s.wrongStatus,
    _ => s.failed,
  };
}

/// A group's money on its registration page (Spec #321 Req 2, 9, 10, 22,
/// 46; #327), for money.read: the fee line by line with Finance's
/// adjustments, what was paid and what is left, Refund due, the buttons
/// Finance's permissions allow, and the money history. Calls [onChanged]
/// after any change, so the page loads it again.
class MoneySection extends ConsumerStatefulWidget {
  const MoneySection({
    super.key,
    required this.event,
    required this.money,
    required this.onChanged,
  });

  final EventModel event;
  final GroupMoney money;
  final VoidCallback onChanged;

  @override
  ConsumerState<MoneySection> createState() => _MoneySectionState();
}

class _MoneySectionState extends ConsumerState<MoneySection> {
  bool _busy = false;

  String _amount(int cents) => formatMoney(cents, widget.money.currency);

  Future<bool> _confirm(String title, String body, String go) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialog) => CpDialog(
          title: title,
          message: body,
          actions: [
            CpButton.text(
              key: const Key('$_k.confirm.cancel'),
              label: context.strings.money.cancel,
              onPressed: () => Navigator.of(dialog).pop(false),
            ),
            CpButton(
              key: const Key('$_k.confirm.go'),
              label: go,
              onPressed: () => Navigator.of(dialog).pop(true),
            ),
          ],
        ),
      ) ==
      true;

  /// Runs one call with its own idempotency key, then reloads the page.
  Future<void> _run(Future<void> Function(String key) call, String done) async {
    final s = context.strings.money;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final key = const Uuid().v4();
    setState(() => _busy = true);
    try {
      await call(key);
      messenger.showSnackBar(SnackBar(content: Text(done)));
      widget.onChanged();
    } on Object catch (e, st) {
      log('money change failed', error: e, stackTrace: st);
      messenger.showSnackBar(SnackBar(content: Text(_refusal(s, e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _noFee() async {
    final s = context.strings.money;
    final on = !widget.money.noFee;
    final sure = on
        ? await _confirm(s.noFeeTitle, s.noFeeBody, s.noFee)
        : await _confirm(s.chargeAgainTitle, s.chargeAgainBody, s.chargeAgain);
    if (!sure || !mounted) return;
    await _run(
      (key) => ref
          .read(memberCallsProvider)
          .setNoFee(
            eventId: widget.event.id,
            registrationId: widget.money.registrationId,
            on: on,
            idempotencyKey: key,
          ),
      on ? s.noFeeDone : s.chargedAgain,
    );
  }

  Future<void> _applyNewPrices() async {
    final s = context.strings.money;
    final now = widget.money.atNewPrices;
    if (now == null) return;
    if (!await _confirm(
          s.applyTitle,
          s.applyBody(_amount(widget.money.total), _amount(now)),
          s.apply,
        ) ||
        !mounted) {
      return;
    }
    await _run(
      (key) => ref
          .read(memberCallsProvider)
          .applyNewPrices(
            eventId: widget.event.id,
            registrationIds: [widget.money.registrationId],
            idempotencyKey: key,
          ),
      s.applied,
    );
  }

  Future<void> _refund() => _openSheet(
    () => RefundSheet(eventId: widget.event.id, money: widget.money),
    context.strings.money.refund,
  );

  /// Closes the refund request with a reason (Req 33c).
  Future<void> _dismiss() async {
    final s = context.strings.money;
    final reason = await showCpTextPrompt(
      context: context,
      title: s.dismissTitle,
      label: s.dismissReason,
      confirmLabel: s.dismissRequest,
      cancelLabel: s.cancel,
      fieldKey: const Key('$_k.dismiss.reason'),
      confirmKey: const Key('$_k.dismiss.go'),
      validator: (v) => (v ?? '').trim().isEmpty || v!.trim().length > 200
          ? s.dismissReason
          : null,
    );
    if (reason == null || reason.trim().isEmpty || !mounted) return;
    await _run(
      (_) => ref
          .read(memberCallsProvider)
          .dismissRefundRequest(
            eventId: widget.event.id,
            registrationId: widget.money.registrationId,
            reason: reason.trim(),
          ),
      s.dismissed,
    );
  }

  Future<void> _openSheet(Widget Function() sheet, String title) async {
    final changed = await showCpSheet<bool>(
      context: context,
      title: title,
      builder: (_) => sheet(),
    );
    if (changed == true) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final form = context.strings.registerForm;
    final cp = context.cp;
    final m = widget.money;
    final event = widget.event;
    final me = ref.watch(currentUserIdProvider) ?? '';
    final canRecord = event.can(me, 'money.record');
    final canRefund = event.can(me, 'money.refund');
    final words = event.wordsIn(context.languageCode);
    final group = words.one('group');
    final sessions = <String, String>{
      for (final session
          in ref.watch(sessionListProvider(event.id)).value ??
              const <SessionModel>[])
        session.id: session.title,
    };
    final muted = cp.type.bodyMedium.copyWith(color: cp.colors.textMuted);
    final locale = Localizations.localeOf(context).toLanguageTag();
    String when(DateTime t) => DateFormat.yMMMd(
      locale,
    ).add_jm().format(inEventZone(t, event.timeZone));
    Widget amountText(int cents, {bool strong = false}) => Text(
      _amount(cents),
      style: (strong ? cp.type.titleMedium : cp.type.bodyLarge).copyWith(
        color: cp.colors.text,
      ),
    );
    final status = m.status;

    return Column(
      key: const Key('$_k.section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.lg,
      children: [
        CpSectionHeader(title: s.heading),
        CpCard(
          key: Key('$_k.status.${status?.name ?? 'none'}'),
          padding: EdgeInsets.all(cp.space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: cp.space.sm,
            children: [
              if (status != null)
                PaymentStatusTag(status: status)
              else
                Text(s.notOwing, style: muted),
              _Figure(
                key: const Key('$_k.paid'),
                label: s.paid,
                value: _amount(m.paid),
              ),
              if (m.pending > 0)
                _Figure(
                  key: const Key('$_k.pending'),
                  label: s.pending,
                  value: _amount(m.pending),
                ),
              _Figure(
                key: const Key('$_k.amountToPay'),
                label: s.amountToPay,
                value: _amount(m.amountToPay),
                strong: true,
              ),
              if (m.donationPledged > 0 || m.donationReceived > 0)
                _Figure(
                  key: const Key('$_k.donation'),
                  label: s.donation,
                  value: s.donationOf(
                    _amount(m.donationReceived),
                    _amount(m.donationPledged),
                  ),
                ),
            ],
          ),
        ),
        // Zelle and check reports to confirm or reject (#328).
        if (m.reports.isNotEmpty)
          PendingReports(
            eventId: event.id,
            reports: m.reports,
            currency: m.currency,
            canDecide: canRecord,
            onChanged: widget.onChanged,
          ),
        // Refund due and a cancellation's request (Req 9, 33c; #333).
        if (m.refundDue > 0 || m.refundRequest != null)
          _RefundCard(
            money: m,
            amount: _amount,
            canRefund: canRefund,
            busy: _busy,
            onRefund: _refund,
            onDismiss: _dismiss,
          ),
        CpSectionHeader(title: form.feeTitle),
        CpCard(
          key: const Key('$_k.fee'),
          child: CpRowGroup(
            children: [
              for (final l in m.lines)
                CpListRow(
                  key: Key('$_k.line.${l.personId}'),
                  title: l.name.isEmpty
                      ? context.strings.links.unnamed
                      : l.name,
                  trailing: amountText(l.amount),
                ),
              if (m.groupPrice > 0)
                CpListRow(
                  title: form.feeGroupPrice(group),
                  trailing: amountText(m.groupPrice),
                ),
              if (m.capApplied > 0)
                CpListRow(
                  title: form.feeCap(group),
                  trailing: amountText(-m.capApplied),
                ),
              for (final a in m.addOns)
                CpListRow(
                  title: form.feeAddOn(sessions[a.sessionId] ?? '', a.name),
                  trailing: amountText(a.amount),
                ),
              for (final (i, a) in m.adjustments.indexed)
                CpListRow(
                  key: Key('$_k.adjustment.$i'),
                  title: s.adjustment(a.reason),
                  subtitle: a.by.isEmpty ? null : a.by,
                  trailing: amountText(a.amount),
                ),
              if (m.noFee)
                CpListRow(
                  key: const Key('$_k.noFeeLine'),
                  leading: Icon(
                    CpIcons.paymentNoFee,
                    size: cp.sizes.iconMd,
                    color: cp.colors.textMuted,
                  ),
                  title: s.noFeeLine,
                ),
              CpListRow(
                key: const Key('$_k.total'),
                title: form.feeTotal,
                trailing: amountText(m.total, strong: true),
              ),
            ],
          ),
        ),
        if (m.atNewPrices != null)
          Text(
            s.newPricesNote(_amount(m.atNewPrices!)),
            key: const Key('$_k.newPricesNote'),
            style: muted,
          ),
        if (canRecord || (canRefund && (m.atNewPrices != null || m.refundable)))
          Wrap(
            spacing: cp.space.sm,
            runSpacing: cp.space.sm,
            children: [
              if (canRecord)
                CpButton(
                  key: const Key('$_k.record'),
                  label: s.recordPayment,
                  icon: CpIcons.paymentRecord,
                  onPressed: _busy
                      ? null
                      : () => _openSheet(
                          () => RecordPaymentSheet(
                            eventId: event.id,
                            registrationId: m.registrationId,
                            currency: m.currency,
                          ),
                          s.recordPayment,
                        ),
                ),
              if (canRecord)
                CpButton.secondary(
                  key: const Key('$_k.adjust'),
                  label: s.adjustFee,
                  icon: CpIcons.feeAdjust,
                  onPressed: _busy
                      ? null
                      : () => _openSheet(
                          () => AdjustFeeSheet(
                            eventId: event.id,
                            registrationId: m.registrationId,
                          ),
                          s.adjustFee,
                        ),
                ),
              if (canRecord)
                CpButton.secondary(
                  key: const Key('$_k.noFee'),
                  label: m.noFee ? s.chargeAgain : s.noFee,
                  icon: CpIcons.paymentNoFee,
                  busy: _busy,
                  onPressed: _busy ? null : _noFee,
                ),
              if (canRefund && m.refundable)
                CpButton.secondary(
                  key: const Key('$_k.refund'),
                  label: s.refund,
                  icon: CpIcons.paymentRefunded,
                  onPressed: _busy ? null : _refund,
                ),
              if (canRefund && m.atNewPrices != null)
                CpButton.secondary(
                  key: const Key('$_k.applyNewPrices'),
                  label: s.applyNewPrices,
                  icon: CpIcons.newPrices,
                  busy: _busy,
                  onPressed: _busy ? null : _applyNewPrices,
                ),
            ],
          ),
        CpSectionHeader(title: s.historyHeading),
        if (m.history.isEmpty)
          Text(s.noHistory, key: const Key('$_k.noHistory'), style: muted)
        else
          CpCard(
            key: const Key('$_k.history'),
            child: CpRowGroup(
              children: [
                for (final e in m.history) ...[
                  CpListRow(
                    key: Key('$_k.entry.${e.id}'),
                    leading: Icon(
                      e.kind == MoneyEntryKind.payment
                          ? CpIcons.paymentRecord
                          : CpIcons.moneyHistory,
                      size: cp.sizes.iconMd,
                      color: cp.colors.textMuted,
                    ),
                    title: _entryTitle(s, e),
                    subtitle: [
                      if (e.reference case final ref? when ref.isNotEmpty)
                        s.referenceLine(ref),
                      if (e.reason case final reason? when reason.isNotEmpty)
                        reason,
                      context.strings.committee.byWhen(
                        e.by.isEmpty ? context.strings.committee.system : e.by,
                        e.at == null ? '' : when(e.at!),
                      ),
                    ].join(' · '),
                    trailing: amountText(e.amount),
                  ),
                  // Its numbered receipt (#332), which money.read may read.
                  if (e.receiptNumber case final number?)
                    ReceiptDownload(
                      key: Key('$_k.receiptRow.$number'),
                      keyPrefix: '$_k.receipt',
                      number: number,
                      eventId: event.id,
                    ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  String _entryTitle(MoneyStrings s, MoneyHistoryEntry e) => switch (e.kind) {
    MoneyEntryKind.payment => s.method(e.method),
    MoneyEntryKind.refund => s.entryRefund,
    MoneyEntryKind.adjustment when e.noFee == true => s.entryNoFee,
    MoneyEntryKind.adjustment when e.noFee == false => s.entryChargedAgain,
    MoneyEntryKind.adjustment when e.newPrices => s.entryNewPrices,
    MoneyEntryKind.adjustment => s.entryAdjusted,
    MoneyEntryKind.transfer when e.amount >= 0 => s.entryMovedIn,
    MoneyEntryKind.transfer => s.entryMovedOut,
    _ => s.entryOther,
  };
}

/// Refund due, with a cancellation's request (Req 33c; #333): what was
/// asked and why, or how it was closed; Refund and Dismiss request for
/// money.refund while it is open.
class _RefundCard extends StatelessWidget {
  const _RefundCard({
    required this.money,
    required this.amount,
    required this.canRefund,
    required this.busy,
    required this.onRefund,
    required this.onDismiss,
  });

  final GroupMoney money;
  final String Function(int) amount;
  final bool canRefund;
  final bool busy;
  final VoidCallback onRefund;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    final m = money;
    final request = m.refundRequest;
    final muted = cp.type.bodyMedium.copyWith(color: cp.colors.textMuted);
    final open = request?.open ?? false;
    return CpCard(
      key: Key('$_k.refundDue.${request?.status.name ?? 'overpaid'}'),
      padding: EdgeInsets.all(cp.space.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: cp.space.sm,
        children: [
          Icon(
            m.refundDue > 0 || open ? CpIcons.statusInfo : CpIcons.statusDone,
            size: cp.sizes.iconMd,
            color: m.refundDue > 0 || open ? cp.colors.due : cp.colors.done,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: cp.space.xs,
              children: [
                if (m.refundDue > 0)
                  Text(
                    s.refundDue(amount(m.refundDue)),
                    key: const Key('$_k.refundDue'),
                    style: cp.type.titleMedium.copyWith(color: cp.colors.text),
                  ),
                if (request != null)
                  Text(
                    switch (request.status) {
                      RefundRequestStatus.open =>
                        request.suggested == RefundSuggestion.full
                            ? s.refundRequestFull(amount(request.amount))
                            : s.refundRequestPolicy(
                                amount(request.amount),
                                '${request.percent}',
                              ),
                      RefundRequestStatus.refunded => s.refundRequestRefunded,
                      RefundRequestStatus.dismissed => s.refundRequestDismissed(
                        request.reason ?? '',
                      ),
                    },
                    key: const Key('$_k.refundRequest'),
                    style: open
                        ? cp.type.bodyLarge.copyWith(color: cp.colors.text)
                        : muted,
                  ),
                if (m.refundDue > 0) Text(s.refundDueHelp, style: muted),
                if (canRefund && open)
                  Wrap(
                    spacing: cp.space.sm,
                    runSpacing: cp.space.sm,
                    children: [
                      CpButton(
                        key: const Key('$_k.refundRequest.refund'),
                        label: s.refund,
                        icon: CpIcons.paymentRefunded,
                        onPressed: busy ? null : onRefund,
                      ),
                      CpButton.secondary(
                        key: const Key('$_k.refundRequest.dismiss'),
                        label: s.dismissRequest,
                        busy: busy,
                        onPressed: busy ? null : onDismiss,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A label with its amount, stacked when the text is large (UI
/// conventions: below 260 px of text width).
class _Figure extends StatelessWidget {
  const _Figure({
    super.key,
    required this.label,
    required this.value,
    this.strong = false,
  });

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final cp = context.cp;
    final style = (strong ? cp.type.titleMedium : cp.type.bodyLarge).copyWith(
      color: cp.colors.text,
    );
    return LayoutBuilder(
      builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final label_ = Text(label, style: style);
        final value_ = Text(value, style: style);
        if (box.maxWidth / scale < 260) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [label_, value_],
          );
        }
        return Row(
          spacing: cp.space.sm,
          children: [
            Expanded(child: label_),
            value_,
          ],
        );
      },
    );
  }
}

/// Records cash or a check (Req 22). One idempotency key per sheet, so
/// trying again after a failure never records twice.
class RecordPaymentSheet extends ConsumerStatefulWidget {
  const RecordPaymentSheet({
    super.key,
    required this.eventId,
    required this.registrationId,
    required this.currency,
  });

  final String eventId;
  final String registrationId;
  final String currency;

  @override
  ConsumerState<RecordPaymentSheet> createState() => _RecordPaymentState();
}

class _RecordPaymentState extends ConsumerState<RecordPaymentSheet> {
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  final _key = const Uuid().v4();
  String _method = 'cash';
  bool _tried = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  int? get _cents {
    final cents = parseAmount(_amount.text);
    return cents == null || cents <= 0 ? null : cents;
  }

  bool get _referenceMissing =>
      _method == 'check' && _reference.text.trim().isEmpty;

  Future<void> _save() async {
    setState(() => _tried = true);
    final cents = _cents;
    if (cents == null || _referenceMissing) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final s = context.strings.money;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref
          .read(memberCallsProvider)
          .recordPayment(
            eventId: widget.eventId,
            registrationId: widget.registrationId,
            amount: cents,
            method: _method,
            reference: _reference.text.trim().isEmpty
                ? null
                : _reference.text.trim(),
            idempotencyKey: _key,
          );
      messenger.showSnackBar(SnackBar(content: Text(s.recorded)));
      navigator.pop(true);
    } on Object catch (e, st) {
      log('recordPayment failed', error: e, stackTrace: st);
      if (mounted) setState(() => _error = _refusal(s, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.lg,
      children: [
        CpTextField(
          fieldKey: const Key('$_k.recordSheet.amount'),
          label: s.amount,
          controller: _amount,
          required: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: _tried && _cents == null ? s.amountInvalid : null,
          onChanged: (_) => setState(() {}),
        ),
        CpChoiceChips<String>(
          label: s.methodLabel,
          choices: [
            CpChoice('cash', s.cash, key: const Key('$_k.recordSheet.cash')),
            CpChoice('check', s.check, key: const Key('$_k.recordSheet.check')),
          ],
          selected: {_method},
          onChanged: (v) {
            if (v.isNotEmpty) setState(() => _method = v.first);
          },
        ),
        CpTextField(
          fieldKey: const Key('$_k.recordSheet.reference'),
          label: _method == 'check' ? s.checkNumber : s.reference,
          help: _method == 'check' ? null : s.referenceHelp,
          required: _method == 'check',
          controller: _reference,
          maxLength: 100,
          error: _tried && _referenceMissing ? s.checkNumberNeeded : null,
          onChanged: (_) => setState(() {}),
        ),
        if (_error != null)
          Text(
            _error!,
            key: const Key('$_k.recordSheet.error'),
            style: cp.type.bodyMedium.copyWith(color: cp.colors.overdue),
          ),
        CpButton(
          key: const Key('$_k.recordSheet.save'),
          label: s.record,
          icon: CpIcons.paymentRecord,
          busy: _busy,
          expand: true,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}

/// Changes a group's fee by an amount, up or down, with a reason (Req 10).
class AdjustFeeSheet extends ConsumerStatefulWidget {
  const AdjustFeeSheet({
    super.key,
    required this.eventId,
    required this.registrationId,
  });

  final String eventId;
  final String registrationId;

  @override
  ConsumerState<AdjustFeeSheet> createState() => _AdjustFeeState();
}

class _AdjustFeeState extends ConsumerState<AdjustFeeSheet> {
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  final _key = const Uuid().v4();
  bool _add = false;
  bool _tried = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  int? get _cents {
    final cents = parseAmount(_amount.text);
    return cents == null || cents <= 0 ? null : cents;
  }

  Future<void> _save() async {
    setState(() => _tried = true);
    final cents = _cents;
    final reason = _reason.text.trim();
    if (cents == null || reason.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final s = context.strings.money;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref
          .read(memberCallsProvider)
          .adjustFee(
            eventId: widget.eventId,
            registrationId: widget.registrationId,
            amount: _add ? cents : -cents,
            reason: reason,
            idempotencyKey: _key,
          );
      messenger.showSnackBar(SnackBar(content: Text(s.adjusted)));
      navigator.pop(true);
    } on Object catch (e, st) {
      log('adjustFee failed', error: e, stackTrace: st);
      if (mounted) setState(() => _error = _refusal(s, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.lg,
      children: [
        CpChoiceChips<bool>(
          label: s.adjustFee,
          choices: [
            CpChoice(
              false,
              s.adjustTake,
              key: const Key('$_k.adjustSheet.take'),
            ),
            CpChoice(true, s.adjustAdd, key: const Key('$_k.adjustSheet.add')),
          ],
          selected: {_add},
          onChanged: (v) {
            if (v.isNotEmpty) setState(() => _add = v.first);
          },
        ),
        CpTextField(
          fieldKey: const Key('$_k.adjustSheet.amount'),
          label: s.amount,
          controller: _amount,
          required: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: _tried && _cents == null ? s.amountInvalid : null,
          onChanged: (_) => setState(() {}),
        ),
        CpTextField(
          fieldKey: const Key('$_k.adjustSheet.reason'),
          label: s.reason,
          controller: _reason,
          required: true,
          maxLength: 200,
          error: _tried && _reason.text.trim().isEmpty ? s.reasonNeeded : null,
          onChanged: (_) => setState(() {}),
        ),
        if (_error != null)
          Text(
            _error!,
            key: const Key('$_k.adjustSheet.error'),
            style: cp.type.bodyMedium.copyWith(color: cp.colors.overdue),
          ),
        CpButton(
          key: const Key('$_k.adjustSheet.save'),
          label: s.adjust,
          busy: _busy,
          expand: true,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}
