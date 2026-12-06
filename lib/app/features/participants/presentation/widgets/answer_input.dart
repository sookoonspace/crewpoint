import 'package:flutter/material.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/custom_field.dart';

/// One custom question in the design system's look (Spec #186 Req 29):
/// choices as tappable chips, yes or no side by side, dates in the
/// platform's picker. Text answers own their controller here, so it lives
/// exactly as long as the question is on screen.
///
/// Keys: `{keyPrefix}.answer.{fieldId}` on the input, and
/// `{keyPrefix}.answer.{fieldId}.{option}` on each choice.
class AnswerInput extends StatefulWidget {
  const AnswerInput({
    super.key,
    required this.field,
    required this.value,
    required this.onChanged,
    required this.keyPrefix,
    this.showError = false,
    this.language = 'en',
  });

  final CustomField field;
  final Object? value;
  final ValueChanged<Object?> onChanged;
  final String keyPrefix;

  /// Shows what is wrong with [value], once a save has been tried.
  final bool showError;

  /// The language to ask in: translated screens pass
  /// `context.languageCode`, so the organizer's Gujarati question and
  /// choices show with Gujarati words around them (Spec #233 Req 57, 58).
  /// Answers keep the English choice whatever the language.
  final String language;

  @override
  State<AnswerInput> createState() => _AnswerInputState();
}

class _AnswerInputState extends State<AnswerInput> {
  TextEditingController? _text;

  bool get _typed =>
      widget.field.type == FieldType.text ||
      widget.field.type == FieldType.number;

  @override
  void initState() {
    super.initState();
    if (_typed) {
      _text = TextEditingController(text: widget.value?.toString() ?? '');
    }
  }

  @override
  void didUpdateWidget(AnswerInput old) {
    super.didUpdateWidget(old);
    // Answers copied from someone else ("Same answers as") arrive here.
    final text = _text;
    if (text != null && widget.value != _parse(text.text)) {
      text.text = widget.value?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _text?.dispose();
    super.dispose();
  }

  Object? _parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (widget.field.type == FieldType.number) {
      return num.tryParse(trimmed) ?? trimmed;
    }
    return raw;
  }

  AnswerStrings _strings(BuildContext context) => widget.language == 'gu'
      ? context.strings.answers
      : AppStrings.fallbackEnglish.answers;

  String? _error(BuildContext context) {
    if (!widget.showError) return null;
    final strings = _strings(context);
    return switch (checkAnswer(widget.field, widget.value)) {
      null => null,
      AnswerProblem.required =>
        _typed ? strings.enterAnswer : strings.chooseAnswer,
      AnswerProblem.tooLong => strings.tooLong,
      AnswerProblem.wrongType || AnswerProblem.notAnOption => strings.wrong,
    };
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.field;
    final strings = _strings(context);
    final label = field.labelIn(widget.language);
    final key = '${widget.keyPrefix}.answer.${field.id}';
    final error = _error(context);
    final labelIcon = field.isPrivate ? CpIcons.lock : null;
    final value = widget.value;
    switch (field.type) {
      case FieldType.text:
      case FieldType.number:
        return CpTextField(
          label: label,
          fieldKey: Key(key),
          controller: _text,
          required: field.required,
          requiredLabel: strings.required,
          labelIcon: labelIcon,
          error: error,
          keyboardType: field.type == FieldType.number
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          maxLength: field.type == FieldType.text ? maxTextAnswer : null,
          onChanged: (raw) => widget.onChanged(_parse(raw)),
        );
      case FieldType.date:
        final now = DateTime.now();
        final date = value is String ? DateTime.tryParse(value) : null;
        return CpDateField(
          key: Key(key),
          label: label,
          value: date,
          required: field.required,
          requiredLabel: strings.required,
          labelIcon: labelIcon,
          error: error,
          firstDate: DateTime(1900),
          lastDate: DateTime(now.year + 10),
          format: (d) => MaterialLocalizations.of(context).formatShortDate(d),
          clearLabel: field.required
              ? null
              : MaterialLocalizations.of(context).deleteButtonTooltip,
          onChanged: (d) => widget.onChanged(d == null ? null : _isoDate(d)),
        );
      case FieldType.yesNo:
        return CpField(
          label: label,
          required: field.required,
          requiredLabel: strings.required,
          labelIcon: labelIcon,
          error: error,
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: context.cp.sizes.avatarLg * 4,
              ),
              child: CpSegmented<bool>(
                key: Key(key),
                semanticLabel: label,
                choices: [
                  CpChoice(true, strings.yes, key: Key('$key.yes')),
                  CpChoice(false, strings.no, key: Key('$key.no')),
                ],
                selected: value is bool ? value : null,
                onChanged: widget.onChanged,
              ),
            ),
          ),
        );
      case FieldType.singleChoice:
      case FieldType.multiChoice:
        final multiple = field.type == FieldType.multiChoice;
        final chosen = <String>{
          if (value is String) value,
          if (value is List) ...value.whereType<String>(),
        };
        return CpChoiceChips<String>(
          key: Key(key),
          label: label,
          multiple: multiple,
          required: field.required,
          requiredLabel: strings.required,
          labelIcon: labelIcon,
          error: error,
          choices: [
            for (final o in field.options)
              CpChoice(
                o,
                field.optionIn(o, widget.language),
                key: Key('$key.$o'),
              ),
          ],
          selected: chosen,
          onChanged: (next) => widget.onChanged(
            next.isEmpty
                ? null
                : multiple
                // Keep the organizer's order.
                ? [
                    for (final o in field.options)
                      if (next.contains(o)) o,
                  ]
                : next.single,
          ),
        );
    }
  }
}

/// A calendar date as `YYYY-MM-DD`.
String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';
