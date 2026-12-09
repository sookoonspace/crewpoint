import 'dart:developer';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_format.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';

const _k = 'registration.money.reports';

String _failure(MoneyStrings s, Object e) {
  final details = e is FirebaseFunctionsException ? e.details : null;
  return switch (details is Map ? details['reason'] : null) {
    'wrongStatus' => s.wrongStatus,
    'notPriced' => s.notPriced,
    _ => s.failed,
  };
}

/// Zelle and check reports waiting for Finance (Spec #321 Req 21, 46;
/// #328), each with Confirm and Reject for money.record. Calls [onChanged]
/// after a decision, so the page loads again.
class PendingReports extends StatelessWidget {
  const PendingReports({
    super.key,
    required this.eventId,
    required this.reports,
    required this.currency,
    required this.canDecide,
    required this.onChanged,
  });

  final String eventId;
  final List<PaymentReport> reports;
  final String currency;
  final bool canDecide;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String sent(String iso) {
      final d = DateTime.tryParse(iso);
      return d == null ? iso : DateFormat.yMMMd(locale).format(d);
    }

    Future<void> open(Widget sheet, String title) async {
      final done = await showCpSheet<bool>(
        context: context,
        title: title,
        builder: (_) => sheet,
      );
      if (done == true) onChanged();
    }

    return Column(
      key: const Key('$_k.section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.md,
      children: [
        CpSectionHeader(title: s.reportsHeading),
        for (final r in reports)
          CpCard(
            key: Key('$_k.${r.id}'),
            padding: EdgeInsets.all(cp.space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: cp.space.sm,
              children: [
                Row(
                  spacing: cp.space.sm,
                  children: [
                    Icon(
                      CpIcons.statusDue,
                      size: cp.sizes.iconMd,
                      color: cp.colors.due,
                      semanticLabel: s.reportWaiting,
                    ),
                    Expanded(
                      child: Text(
                        s.reportLine(
                          s.method(r.method.name),
                          formatMoney(r.amount, currency),
                          sent(r.sentOn),
                        ),
                        style: cp.type.titleSmall.copyWith(
                          color: cp.colors.text,
                        ),
                      ),
                    ),
                  ],
                ),
                if (r.checkNumber case final n? when n.isNotEmpty)
                  Text(
                    s.referenceLine(n),
                    style: cp.type.bodyMedium.copyWith(
                      color: cp.colors.textMuted,
                    ),
                  ),
                if (r.senderName case final n? when n.isNotEmpty)
                  Text(
                    s.reportFrom(n),
                    style: cp.type.bodyMedium.copyWith(
                      color: cp.colors.textMuted,
                    ),
                  ),
                if (canDecide)
                  Wrap(
                    spacing: cp.space.sm,
                    runSpacing: cp.space.sm,
                    children: [
                      CpButton(
                        key: Key('$_k.${r.id}.confirm'),
                        label: s.confirm,
                        icon: CpIcons.statusDone,
                        onPressed: () => open(
                          ConfirmReportSheet(
                            eventId: eventId,
                            report: r,
                            currency: currency,
                          ),
                          s.confirmTitle,
                        ),
                      ),
                      CpButton.secondary(
                        key: Key('$_k.${r.id}.reject'),
                        label: s.reject,
                        icon: CpIcons.actionClose,
                        onPressed: () => open(
                          RejectReportSheet(eventId: eventId, report: r),
                          s.rejectTitle,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Confirms a report with the amount actually received (C-15), and
/// optionally how much of it goes to the donation (else fee first).
class ConfirmReportSheet extends ConsumerStatefulWidget {
  const ConfirmReportSheet({
    super.key,
    required this.eventId,
    required this.report,
    required this.currency,
  });

  final String eventId;
  final PaymentReport report;
  final String currency;

  @override
  ConsumerState<ConfirmReportSheet> createState() => _ConfirmReportState();
}

class _ConfirmReportState extends ConsumerState<ConfirmReportSheet> {
  late final _amount = TextEditingController(
    text: amountText(widget.report.amount),
  );
  final _donation = TextEditingController();
  bool _tried = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _donation.dispose();
    super.dispose();
  }

  int? get _cents {
    final c = parseAmount(_amount.text);
    return c == null || c <= 0 ? null : c;
  }

  /// Null when empty (fee first); -1 when unreadable or too much.
  int? get _toDonation {
    if (_donation.text.trim().isEmpty) return null;
    final c = parseAmount(_donation.text);
    if (c == null || (_cents != null && c > _cents!)) return -1;
    return c;
  }

  Future<void> _save() async {
    setState(() => _tried = true);
    final cents = _cents;
    final donation = _toDonation;
    if (cents == null || donation == -1) return;
    final s = context.strings.money;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(memberCallsProvider)
          .confirmPaymentReport(
            eventId: widget.eventId,
            reportId: widget.report.id,
            amount: cents,
            donationPart: donation,
          );
      messenger.showSnackBar(SnackBar(content: Text(s.confirmed)));
      navigator.pop(true);
    } on Object catch (e, st) {
      log('confirmPaymentReport failed', error: e, stackTrace: st);
      if (mounted) setState(() => _error = _failure(s, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    const k = '$_k.confirmSheet';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.lg,
      children: [
        Text(
          s.confirmHelp,
          style: cp.type.bodyMedium.copyWith(color: cp.colors.textMuted),
        ),
        CpTextField(
          fieldKey: const Key('$k.amount'),
          label: s.received,
          controller: _amount,
          required: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: _tried && _cents == null ? s.amountInvalid : null,
          onChanged: (_) => setState(() {}),
        ),
        CpTextField(
          fieldKey: const Key('$k.donation'),
          label: s.toDonation,
          help: s.toDonationHelp,
          controller: _donation,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: _tried && _toDonation == -1 ? s.donationTooMuch : null,
          onChanged: (_) => setState(() {}),
        ),
        if (_error != null)
          Text(
            _error!,
            key: const Key('$k.error'),
            style: cp.type.bodyMedium.copyWith(color: cp.colors.overdue),
          ),
        CpButton(
          key: const Key('$k.save'),
          label: s.confirm,
          icon: CpIcons.statusDone,
          busy: _busy,
          expand: true,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}

/// Rejects a report with a reason (C-14); the contact is emailed it.
class RejectReportSheet extends ConsumerStatefulWidget {
  const RejectReportSheet({
    super.key,
    required this.eventId,
    required this.report,
  });

  final String eventId;
  final PaymentReport report;

  @override
  ConsumerState<RejectReportSheet> createState() => _RejectReportState();
}

class _RejectReportState extends ConsumerState<RejectReportSheet> {
  final _reason = TextEditingController();
  bool _tried = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _tried = true);
    final reason = _reason.text.trim();
    if (reason.isEmpty) return;
    final s = context.strings.money;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(memberCallsProvider)
          .rejectPaymentReport(
            eventId: widget.eventId,
            reportId: widget.report.id,
            reason: reason,
          );
      messenger.showSnackBar(SnackBar(content: Text(s.rejected)));
      navigator.pop(true);
    } on Object catch (e, st) {
      log('rejectPaymentReport failed', error: e, stackTrace: st);
      if (mounted) setState(() => _error = _failure(s, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    const k = '$_k.rejectSheet';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.lg,
      children: [
        Text(
          s.rejectHelp,
          style: cp.type.bodyMedium.copyWith(color: cp.colors.textMuted),
        ),
        CpTextField(
          fieldKey: const Key('$k.reason'),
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
            key: const Key('$k.error'),
            style: cp.type.bodyMedium.copyWith(color: cp.colors.overdue),
          ),
        CpButton.destructive(
          key: const Key('$k.save'),
          label: s.reject,
          busy: _busy,
          expand: true,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}
