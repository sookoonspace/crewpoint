import 'package:flutter/material.dart';

import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/features/money/domain/money_state.dart';

/// The icon and colour for a payment status (Req 71: status shown with an
/// icon and colour together).
(IconData, Color) paymentLook(CpTokens cp, PaymentStatus status) =>
    switch (status) {
      PaymentStatus.paid => (CpIcons.statusDone, cp.colors.done),
      PaymentStatus.partlyPaid => (CpIcons.statusDoing, cp.colors.due),
      PaymentStatus.pending => (CpIcons.statusDue, cp.colors.due),
      PaymentStatus.unpaid => (CpIcons.statusOverdue, cp.colors.overdue),
      PaymentStatus.disputed => (CpIcons.paymentDisputed, cp.colors.overdue),
      PaymentStatus.refunded => (CpIcons.paymentRefunded, cp.colors.textMuted),
      PaymentStatus.noFee => (CpIcons.paymentNoFee, cp.colors.textMuted),
    };

/// A payment status as an icon, named for screen readers.
class PaymentStatusIcon extends StatelessWidget {
  const PaymentStatusIcon({super.key, required this.status, this.size});

  final PaymentStatus status;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final cp = context.cp;
    final (icon, color) = paymentLook(cp, status);
    return Icon(
      icon,
      size: size ?? cp.sizes.iconMd,
      color: color,
      semanticLabel: context.strings.money.status(status),
    );
  }
}

/// A payment status as a tag, with its icon and colour.
class PaymentStatusTag extends StatelessWidget {
  const PaymentStatusTag({super.key, required this.status});

  final PaymentStatus status;

  @override
  Widget build(BuildContext context) {
    final cp = context.cp;
    final (icon, color) = paymentLook(cp, status);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: cp.space.xs,
      children: [
        Icon(icon, size: cp.sizes.iconMd, color: color),
        Flexible(
          child: Text(
            context.strings.money.status(status),
            style: cp.type.titleMedium.copyWith(color: cp.colors.text),
          ),
        ),
      ],
    );
  }
}
