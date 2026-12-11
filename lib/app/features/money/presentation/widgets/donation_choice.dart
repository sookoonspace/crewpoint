import 'package:flutter/material.dart';
import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/features/money/domain/money_format.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';

/// A donation choice (Spec #321 Req 27, #331): the organizer's suggested
/// amounts, "Other amount" with a field, and "No, thank you", nothing
/// pre-selected. Used by the form's Donation step and My registration's
/// donation sheet. [amount] is in cents: null while nothing is chosen (or
/// "Other amount" not yet typed), 0 for "No, thank you".
class DonationChoice extends StatefulWidget {
  const DonationChoice({
    super.key,
    required this.keyPrefix,
    required this.currency,
    required this.suggested,
    required this.amount,
    required this.other,
    required this.onChanged,
    this.error,
  });

  final String keyPrefix;
  final String currency;
  final List<int> suggested;
  final int? amount;
  final bool other;
  final void Function(int? amount, {required bool other}) onChanged;

  /// Shown under "Other amount"'s field.
  final String? error;

  @override
  State<DonationChoice> createState() => _DonationChoiceState();
}

class _DonationChoiceState extends State<DonationChoice> {
  late final _amount = TextEditingController(
    text: widget.other && widget.amount != null
        ? amountText(widget.amount!)
        : '',
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  static const _other = 'other';
  static const _none = 'none';

  Set<String> get _selected {
    final a = widget.amount;
    if (widget.other) return {_other};
    if (a == 0) return {_none};
    if (a != null && widget.suggested.contains(a)) return {'$a'};
    return {};
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings.money;
    final cp = context.cp;
    final k = widget.keyPrefix;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.lg,
      children: [
        CpChoiceChips<String>(
          key: Key('$k.choices'),
          label: s.donationChoose,
          choices: [
            for (final a in widget.suggested)
              CpChoice(
                '$a',
                formatMoney(a, widget.currency),
                key: Key('$k.amount.$a'),
              ),
            CpChoice(_other, s.donationOther, key: Key('$k.other')),
            CpChoice(_none, s.donationNone, key: Key('$k.none')),
          ],
          selected: _selected,
          onChanged: (next) {
            final v = next.firstOrNull;
            switch (v) {
              case null:
                widget.onChanged(null, other: false);
              case _other:
                widget.onChanged(parseAmount(_amount.text), other: true);
              case _none:
                widget.onChanged(0, other: false);
              default:
                widget.onChanged(int.parse(v), other: false);
            }
          },
        ),
        if (widget.other)
          CpTextField(
            fieldKey: Key('$k.other.amount'),
            label: s.donationAmount,
            controller: _amount,
            required: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            error: widget.error,
            onChanged: (text) =>
                widget.onChanged(parseAmount(text), other: true),
          ),
      ],
    );
  }
}
