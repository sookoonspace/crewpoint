import 'dart:developer';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/format/event_time.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/money/domain/my_money.dart';
import 'package:crewpoint_app/app/features/money/domain/money_format.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';
import 'package:crewpoint_app/app/features/money/presentation/widgets/donation_sheet.dart';
import 'package:crewpoint_app/app/features/money/presentation/widgets/pay_card.dart';
import 'package:crewpoint_app/app/features/money/presentation/widgets/payment_status.dart';
import 'package:crewpoint_app/app/features/money/presentation/widgets/receipt_download.dart';

const _k = 'registration.mine.payments';

/// The refund policy in one line (Req 45): "Refunds: 100% until Jun 1,
/// 50% until Jul 1, 0% after that", dates in the event's zone.
String refundPolicyLine(
  MoneyStrings s,
  RefundPolicy policy, {
  required String timeZone,
  required String locale,
}) {
  final steps = [
    for (final step in policy.steps)
      s.refundStep(
        '${step.percent}',
        DateFormat.yMMMd(locale).format(inEventZone(step.until, timeZone)),
      ),
    s.refundAfter('${policy.afterPercent}'),
  ];
  return s.refundPolicy(steps.join(', '));
}

/// The look of one entry in the payments list: Paid, Pending, Rejected
/// or a refund, with an icon and colour together (Req 71).
class _EntryState extends StatelessWidget {
  const _EntryState({
    super.key,
    required this.label,
    required this.icon,
    this.color,
  });

  final String label;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cp = context.cp;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: cp.space.xs,
      children: [
        Icon(icon, size: cp.sizes.iconSm, color: color ?? cp.colors.textMuted),
        Flexible(
          child: Text(
            label,
            style: cp.type.labelMedium.copyWith(color: cp.colors.text),
          ),
        ),
      ],
    );
  }
}

/// My registration's Payments section (Spec #321 Req 20, 45; L32; #328):
/// the fee by person, donation and total, each payment and report with its
/// method, date and status, refunds, the balance due in large type with
/// its status, I paid by Zelle and I'm mailing a check with the details to
/// copy (no bank link, GAP-WED-15), and the refund policy in one line.
/// Pay by card (#330, [PayCard]) under the balance; Download receipt
/// is under each payment (#332). Calls [onChanged] after a report or once a payment
/// page opens, so the page loads again.
class PaymentsSection extends StatelessWidget {
  const PaymentsSection({
    super.key,
    required this.slug,
    required this.money,
    required this.timeZone,
    required this.canReport,
    required this.onChanged,
  });

  final String slug;
  final MyMoney money;
  final String timeZone;

  /// Whether the registration owes its fee now (submitted or pending), so
  /// a payment can be reported.
  final bool canReport;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    final m = money;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String amount(int cents) => formatMoney(cents, m.currency);
    String day(DateTime? t) => t == null
        ? ''
        : DateFormat.yMMMd(locale).format(inEventZone(t, timeZone));
    String sent(String iso) {
      final d = DateTime.tryParse(iso);
      return d == null ? iso : DateFormat.yMMMd(locale).format(d);
    }

    final muted = cp.type.bodyMedium.copyWith(color: cp.colors.textMuted);
    Widget figure(String text, {bool strong = false}) => Text(
      text,
      style: (strong ? cp.type.titleMedium : cp.type.bodyLarge).copyWith(
        color: cp.colors.text,
      ),
    );
    final status = m.status;
    final due = m.amountToPay;
    final reportable = canReport && due > 0;

    // Change, remove or add to the donation (Req 29b, #331).
    Future<void> changeDonation() async {
      final saved = await showCpSheet<bool>(
        context: context,
        title: m.donationPledged > 0 ? s.donationChange : s.donationGive,
        builder: (_) => DonationSheet(
          keyPrefix: '$_k.donation.sheet',
          slug: slug,
          money: m,
        ),
      );
      if (saved == true) onChanged();
    }

    Future<void> report(ReportMethod method) async {
      final sentOk = await showCpSheet<bool>(
        context: context,
        title: method == ReportMethod.zelle ? s.paidZelle : s.mailingCheck,
        builder: (_) => ReportPaymentSheet(
          slug: slug,
          method: method,
          amountToPay: due,
          currency: m.currency,
        ),
      );
      if (sentOk == true) onChanged();
    }

    final entries = <Widget>[
      for (final p in m.payments) ...[
        CpListRow(
          key: Key('$_k.payment.${p.id}'),
          title: p.refund ? s.entryRefund : s.method(p.method),
          subtitle: day(p.at),
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              figure(amount(p.refund ? -p.amount : p.amount)),
              p.refund
                  ? _EntryState(
                      label: s.status(PaymentStatus.refunded),
                      icon: CpIcons.paymentRefunded,
                    )
                  : _EntryState(
                      label: s.status(PaymentStatus.paid),
                      icon: CpIcons.statusDone,
                      color: cp.colors.done,
                    ),
            ],
          ),
        ),
        // Its numbered receipt (Req 37, 45; #332).
        if (p.receiptNumber case final number?)
          ReceiptDownload(
            key: Key('$_k.receiptRow.$number'),
            keyPrefix: '$_k.receipt',
            number: number,
            slug: slug,
          ),
      ],
      for (final r in m.reports)
        CpListRow(
          key: Key('$_k.report.${r.id}'),
          title: s.paymentLine(s.method(r.method.name), sent(r.sentOn)),
          subtitle: r.status == ReportStatus.rejected
              ? s.rejectedReason(r.reason ?? '')
              : s.reportWaiting,
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              figure(amount(r.amount)),
              r.status == ReportStatus.rejected
                  ? _EntryState(
                      key: Key('$_k.report.${r.id}.rejected'),
                      label: s.reportRejected,
                      icon: CpIcons.statusOverdue,
                      color: cp.colors.overdue,
                    )
                  : _EntryState(
                      key: Key('$_k.report.${r.id}.pending'),
                      label: s.status(PaymentStatus.pending),
                      icon: CpIcons.statusDue,
                      color: cp.colors.due,
                    ),
            ],
          ),
        ),
    ];

    return Column(
      key: const Key('$_k.section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.lg,
      children: [
        CpSectionHeader(title: s.paymentsHeading),
        // The balance due in large type, with its status.
        CpCard(
          key: Key('$_k.balance.${status?.name ?? 'none'}'),
          padding: EdgeInsets.all(cp.space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: cp.space.sm,
            children: [
              ?(status == null ? null : PaymentStatusTag(status: status)),
              Text(s.balanceDue, style: muted),
              Text(
                due > 0 ? amount(due) : s.nothingDue,
                key: const Key('$_k.balanceDue'),
                style: cp.type.headlineMedium.copyWith(color: cp.colors.text),
              ),
              if (m.pending > 0)
                Text(
                  '${s.pending}: ${amount(m.pending)}',
                  key: const Key('$_k.pending'),
                  style: muted,
                ),
              // A cancellation's refund request and where it stands (#333).
              if (m.refundRequest case final request?)
                Text(
                  switch (request.status) {
                    RefundRequestStatus.open => s.refundRequested(
                      amount(request.amount),
                    ),
                    RefundRequestStatus.refunded => s.refundSent,
                    RefundRequestStatus.dismissed => s.refundNone(
                      request.reason ?? '',
                    ),
                  },
                  key: Key('$_k.refundRequest.${request.status.name}'),
                  style: cp.type.bodyLarge.copyWith(color: cp.colors.text),
                )
              else if (m.refundDue > 0)
                Text(s.refundDue(amount(m.refundDue)), style: muted),
              // The fee is paid; a pledged donation is not (Req 29a).
              if (m.donationNotSent)
                Text(
                  s.donationNotSent(amount(m.donationOwed)),
                  key: const Key('$_k.donationNotSent'),
                  style: muted,
                ),
            ],
          ),
        ),
        if (canReport && due > 0 && (m.cardReady || m.cardOffered))
          PayCard(
            keyPrefix: '$_k.card',
            slug: slug,
            currency: m.currency,
            amountToPay: due,
            cardReady: m.cardReady,
            partPayments: m.partPayments,
            partMinimum: m.partMinimum,
            processingSince: m.checkout?.openedAt,
            onOpened: onChanged,
          ),
        CpCard(
          key: const Key('$_k.fee'),
          child: CpRowGroup(
            children: [
              for (final (i, l) in m.lines.indexed)
                CpListRow(
                  key: Key('$_k.line.$i'),
                  title: s.feeLine(l.name, l.category, amount(l.amount)),
                ),
              if (m.extras != 0)
                CpListRow(
                  title: s.feeOther,
                  trailing: figure(amount(m.extras)),
                ),
              if (m.noFee) CpListRow(title: s.noFeeLine),
              // Donations kept apart from the fee (Req 48, L14).
              if (m.donationChosen > 0)
                CpListRow(
                  key: const Key('$_k.donation'),
                  title: s.donation,
                  subtitle: m.donationReceived > 0
                      ? s.donationReceived(amount(m.donationReceived))
                      : null,
                  trailing: figure(amount(m.donationChosen)),
                ),
              if (m.donationProcessingHelp > 0)
                CpListRow(
                  key: const Key('$_k.processingHelp'),
                  title: s.processingHelpLine,
                  trailing: figure(amount(m.donationProcessingHelp)),
                ),
              CpListRow(
                key: const Key('$_k.total'),
                title: s.total,
                trailing: figure(amount(m.grandTotal), strong: true),
              ),
            ],
          ),
        ),
        if (canReport && m.donationBox.on)
          CpButton.secondary(
            key: const Key('$_k.donation.change'),
            label: m.donationPledged > 0 ? s.donationChange : s.donationGive,
            icon: CpIcons.donation,
            expand: true,
            onPressed: changeDonation,
          ),
        if (entries.isEmpty)
          Text(s.noPayments, key: const Key('$_k.none'), style: muted)
        else
          CpCard(
            key: const Key('$_k.list'),
            child: CpRowGroup(children: entries),
          ),
        if (reportable && m.offersZelle && (m.zelleTo ?? '').isNotEmpty)
          _Details(
            key: const Key('$_k.zelle'),
            heading: s.payZelleHeading,
            help: s.payZelleHelp,
            rows: [
              ('to', m.zelleTo!),
              if ((m.zelleName ?? '').isNotEmpty) ('name', m.zelleName!),
            ],
            action: CpButton(
              key: const Key('$_k.reportZelle'),
              label: s.paidZelle,
              icon: CpIcons.paymentRecord,
              expand: true,
              onPressed: () => report(ReportMethod.zelle),
            ),
          ),
        if (reportable && m.offersCheck && (m.checkAddress ?? '').isNotEmpty)
          _Details(
            key: const Key('$_k.check'),
            heading: s.payCheckHeading,
            help: s.payCheckHelp(m.checkPayee ?? ''),
            rows: [('address', m.checkAddress!)],
            action: CpButton.secondary(
              key: const Key('$_k.reportCheck'),
              label: s.mailingCheck,
              icon: CpIcons.paymentRecord,
              expand: true,
              onPressed: () => report(ReportMethod.check),
            ),
          ),
        if (m.refundPolicy case final policy?)
          Text(
            refundPolicyLine(s, policy, timeZone: timeZone, locale: locale),
            key: const Key('$_k.refundPolicy'),
            style: muted,
          ),
      ],
    );
  }
}

/// Zelle or check details to copy (GAP-WED-15: no bank link), and the
/// button to report having paid.
class _Details extends StatelessWidget {
  const _Details({
    super.key,
    required this.heading,
    required this.help,
    required this.rows,
    required this.action,
  });

  final String heading;
  final String help;

  /// `(name, value)`; the name makes the Copy button's key.
  final List<(String, String)> rows;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    final prefix = (key as ValueKey<String>?)?.value ?? _k;
    return CpCard(
      padding: EdgeInsets.all(cp.space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: cp.space.sm,
        children: [
          Text(
            heading,
            style: cp.type.titleMedium.copyWith(color: cp.colors.text),
          ),
          Text(
            help,
            style: cp.type.bodyMedium.copyWith(color: cp.colors.textMuted),
          ),
          for (final (name, value) in rows)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: cp.space.sm,
              children: [
                SelectableText(
                  value,
                  style: cp.type.bodyLarge.copyWith(color: cp.colors.text),
                ),
                CpButton.text(
                  key: Key('$prefix.copy.$name'),
                  label: s.copy,
                  icon: CpIcons.actionCopy,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: value));
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(content: Text(s.copied)));
                  },
                ),
              ],
            ),
          action,
        ],
      ),
    );
  }
}

/// "I paid by Zelle" (amount, date, optional sender name) or "I'm mailing
/// a check" (amount, date, number) (Req 20, 16a). Refuses $0 or less,
/// more than 10 times what is due and a future date beside the field,
/// needs a connection, and keeps one idempotency key per sheet, so a retry
/// never reports twice. Pops `true` once sent.
class ReportPaymentSheet extends ConsumerStatefulWidget {
  const ReportPaymentSheet({
    super.key,
    required this.slug,
    required this.method,
    required this.amountToPay,
    required this.currency,
  });

  final String slug;
  final ReportMethod method;
  final int amountToPay;
  final String currency;

  @override
  ConsumerState<ReportPaymentSheet> createState() => _ReportPaymentState();
}

class _ReportPaymentState extends ConsumerState<ReportPaymentSheet> {
  late final _amount = TextEditingController(
    text: amountText(widget.amountToPay),
  );
  final _sender = TextEditingController();
  final _number = TextEditingController();
  final _key = const Uuid().v4();
  late DateTime? _sentOn = _today;
  bool _tried = false;
  bool _busy = false;
  String? _error;

  DateTime get _today {
    final now = ref.read(clockProvider).now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _amount.dispose();
    _sender.dispose();
    _number.dispose();
    super.dispose();
  }

  Set<ReportProblem> get _problems => reportProblems(
    method: widget.method,
    amountText: _amount.text,
    sentOn: _sentOn,
    checkNumber: _number.text,
    amountToPay: widget.amountToPay,
    today: _today,
  );

  Future<void> _send() async {
    setState(() => _tried = true);
    if (_problems.isNotEmpty) return;
    final s = context.strings.money;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!await ref.read(connectivityProvider).isOnline()) {
        if (mounted) setState(() => _error = s.reportOffline);
        return;
      }
      final sender = _sender.text.trim();
      final number = _number.text.trim();
      await ref
          .read(memberCallsProvider)
          .reportPayment(
            slug: widget.slug,
            method: widget.method,
            amount: parseAmount(_amount.text)!,
            sentOn: isoDate(_sentOn!),
            senderName: widget.method == ReportMethod.zelle && sender.isNotEmpty
                ? sender
                : null,
            checkNumber: widget.method == ReportMethod.check ? number : null,
            idempotencyKey: _key,
          );
      messenger.showSnackBar(SnackBar(content: Text(s.reportSent)));
      navigator.pop(true);
    } on Object catch (e, st) {
      log('reportPayment failed', error: e, stackTrace: st);
      final details = e is FirebaseFunctionsException ? e.details : null;
      final reason = details is Map ? details['reason'] : null;
      if (mounted) {
        setState(
          () => _error = switch (reason) {
            'wrongStatus' => s.wrongStatus,
            'notPriced' => s.notPriced,
            _ => s.failed,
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
    final problems = _tried ? _problems : const <ReportProblem>{};
    final locale = Localizations.localeOf(context).toLanguageTag();
    const k = '$_k.sheet';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.lg,
      children: [
        CpTextField(
          fieldKey: const Key('$k.amount'),
          label: s.reportAmount,
          controller: _amount,
          required: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          error: problems.contains(ReportProblem.amount)
              ? s.amountInvalid
              : problems.contains(ReportProblem.tooMuch)
              ? s.reportTooMuch
              : null,
          onChanged: (_) => setState(() {}),
        ),
        CpDateField(
          fieldKey: const Key('$k.date'),
          label: s.reportDate,
          required: true,
          value: _sentOn,
          format: DateFormat.yMMMd(locale).format,
          firstDate: DateTime(2000),
          lastDate: _today,
          error: problems.contains(ReportProblem.date)
              ? s.reportFutureDate
              : null,
          onChanged: (d) => setState(() => _sentOn = d),
        ),
        if (widget.method == ReportMethod.zelle)
          CpTextField(
            fieldKey: const Key('$k.sender'),
            label: s.reportSender,
            help: s.reportSenderHelp,
            controller: _sender,
            maxLength: 100,
          )
        else
          CpTextField(
            fieldKey: const Key('$k.checkNumber'),
            label: s.checkNumber,
            required: true,
            controller: _number,
            maxLength: 30,
            error: problems.contains(ReportProblem.checkNumber)
                ? s.checkNumberNeeded
                : null,
            onChanged: (_) => setState(() {}),
          ),
        if (_error != null)
          Text(
            _error!,
            key: const Key('$k.error'),
            style: cp.type.bodyMedium.copyWith(color: cp.colors.overdue),
          ),
        CpButton(
          key: const Key('$k.send'),
          label: s.reportSend,
          icon: CpIcons.paymentRecord,
          busy: _busy,
          expand: true,
          onPressed: _busy ? null : _send,
        ),
      ],
    );
  }
}
