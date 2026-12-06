/// The default words for each concept, from one data file that the app and the
/// backend both read, so the two cannot drift apart (Req 20). Each concept
/// has English `one` and `other` and Gujarati forms under `gu` (Spec #233
/// Req 58).
class LabelDefaults {
  LabelDefaults.fromJson(Map<String, dynamic> json)
    : _forms = {
        for (final entry in json.entries)
          entry.key: {
            for (final form in (entry.value as Map<String, dynamic>).entries)
              if (form.value is String) form.key: form.value as String,
          },
      },
      _gujarati = {
        for (final entry in json.entries)
          if ((entry.value as Map<String, dynamic>)['gu'] is Map)
            entry.key: ((entry.value as Map<String, dynamic>)['gu'] as Map)
                .cast<String, String>(),
      };

  /// Inside `functions/src` so the deployed functions bundle the same file.
  static const assetPath = 'functions/src/shared/label_defaults.json';

  /// Set once at startup, before the app runs.
  static late LabelDefaults current;

  final Map<String, Map<String, String>> _forms;
  final Map<String, Map<String, String>> _gujarati;

  /// Every concept, in the order settings shows them.
  List<String> get concepts => [..._forms.keys];

  String form(String concept, String form, {String language = 'en'}) {
    final forms = _forms[concept];
    if (forms == null) throw ArgumentError.value(concept, 'concept');
    if (language == 'gu') {
      final gu = _gujarati[concept]?[form];
      if (gu != null) return gu;
    }
    return forms[form]!;
  }
}

/// Returns an event's word for a concept, or the default, in singular or
/// plural, in [language].
///
/// A label is `{one, other, gu: {one, other}}`. In Gujarati the organizer's
/// Gujarati word comes first, then their English word (where Gujarati is
/// missing, English shows; Req 58), then the Gujarati default. Only screens
/// already translated ask for Gujarati words (`wordsIn`), so an English
/// sentence never holds a Gujarati word.
class LabelResolver {
  const LabelResolver(this._labels, {this.language = 'en'});

  final Map<String, dynamic> _labels;

  /// `en` or `gu`.
  final String language;

  static String? _text(Object? forms, String form) {
    if (forms is! Map) return null;
    final text = forms[form];
    return text is String && text.trim().isNotEmpty ? text.trim() : null;
  }

  static String? _either(Object? forms, String form) =>
      _text(forms, form) ?? _text(forms, form == 'one' ? 'other' : 'one');

  /// The label's text for [form], or null when it is unset or badly shaped.
  String? _custom(String concept, String form) {
    final label = _labels[concept];
    if (language == 'gu') {
      final gu = label is Map ? label['gu'] : null;
      return _either(gu, form) ?? _either(label, form);
    }
    return _either(label, form);
  }

  /// The English word the organizer typed for this exact form, if any.
  String? customForm(String concept, String form) =>
      _text(_labels[concept], form);

  /// The Gujarati word the organizer typed for this exact form, if any.
  String? customGujarati(String concept, String form) {
    final label = _labels[concept];
    return _text(label is Map ? label['gu'] : null, form);
  }

  String one(String concept) =>
      _custom(concept, 'one') ??
      LabelDefaults.current.form(concept, 'one', language: language);

  String other(String concept) =>
      _custom(concept, 'other') ??
      LabelDefaults.current.form(concept, 'other', language: language);

  /// For running text, such as "3 members".
  String count(String concept, int n) =>
      '$n ${(n == 1 ? one(concept) : other(concept)).toLowerCase()}';
}
