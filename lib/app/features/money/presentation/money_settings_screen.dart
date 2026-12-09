import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/format/event_time.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/core/services/callable_errors.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/event.dart';
import 'package:crewpoint_app/app/features/dashboard/presentation/roles/role_views.dart';
import 'package:crewpoint_app/app/features/money/application/money_account_provider.dart';
import 'package:crewpoint_app/app/features/money/domain/money_account.dart';
import 'package:crewpoint_app/app/features/money/presentation/widgets/stripe_account.dart';
import 'package:crewpoint_app/app/features/money/domain/money_settings.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';
import 'package:crewpoint_app/app/features/registration/domain/registration_settings.dart';
import 'package:crewpoint_app/app/features/schedule/domain/models/session.dart';

/// Event settings → Fees and payments (Spec #321 Req 44; #325, route
/// `settings/money`): card payments' status, prices, ways to pay with Zelle
/// and check details, help with processing fees, "Payment needed to
/// confirm", the pay-by date and part payments, the donation box, the
/// refund policy and receipt details. Opens with `event.manage` or
/// `money.refund` (so Finance reaches it) and saves through
/// `saveMoneySettings` with `money.refund` only. Events in a currency money
/// cannot use see only a note.
class MoneySettingsScreen extends ConsumerStatefulWidget {
  const MoneySettingsScreen({super.key, required this.event});

  final EventModel event;

  @override
  ConsumerState<MoneySettingsScreen> createState() =>
      _MoneySettingsScreenState();
}

/// A price tier as the screen edits it.
class _TierDraft {
  _TierDraft(this.id, {this.until, String name = '', String nameGu = ''})
    : name = TextEditingController(text: name),
      nameGu = TextEditingController(text: nameGu);

  final int id;
  DateTime? until;
  final TextEditingController name;
  final TextEditingController nameGu;
  final Map<String, TextEditingController> prices = {};

  void dispose() {
    name.dispose();
    nameGu.dispose();
    for (final c in prices.values) {
      c.dispose();
    }
  }
}

/// A refund step as the screen edits it.
class _StepDraft {
  _StepDraft(this.id, {this.until, String percent = ''})
    : percent = TextEditingController(text: percent);

  final int id;
  DateTime? until;
  final TextEditingController percent;
}

class _MoneySettingsScreenState extends ConsumerState<MoneySettingsScreen> {
  MoneySettings? _saved;
  String _savedSignature = '';

  final Map<String, TextEditingController> _categoryPrices = {};
  final Map<String, TextEditingController> _addOns = {};
  final _uncategorised = TextEditingController();
  final _perGroup = TextEditingController();
  final _groupCap = TextEditingController();
  final _zelleTo = TextEditingController();
  final _zelleName = TextEditingController();
  final _checkPayee = TextEditingController();
  final _checkAddress = TextEditingController();
  final _partMinimum = TextEditingController();
  final _donationHeading = TextEditingController();
  final _donationHeadingGu = TextEditingController();
  final _donationNote = TextEditingController();
  final _donationNoteGu = TextEditingController();
  final _suggested = TextEditingController();
  final _refundAfter = TextEditingController();
  final _legalName = TextEditingController();
  final _address = TextEditingController();
  final _ein = TextEditingController();
  final _prefix = TextEditingController();

  final List<_TierDraft> _tiers = [];
  final List<_StepDraft> _steps = [];
  int _nextId = 0;

  Set<MoneyMethod> _methods = {};
  bool _processingHelp = false;
  bool _paymentToConfirm = false;
  DateTime? _payBy;
  bool _partPayments = false;
  bool _donation = false;
  bool _refundOn = false;
  bool _keepCardFee = false;
  bool _charity = false;

  bool _busy = false;
  bool _tried = false;
  String? _error;

  EventModel get _event => widget.event;

  List<TextEditingController> get _fixed => [
    _uncategorised,
    _perGroup,
    _groupCap,
    _zelleTo,
    _zelleName,
    _checkPayee,
    _checkAddress,
    _partMinimum,
    _donationHeading,
    _donationHeadingGu,
    _donationNote,
    _donationNoteGu,
    _suggested,
    _refundAfter,
    _legalName,
    _address,
    _ein,
    _prefix,
  ];

  @override
  void initState() {
    super.initState();
    for (final c in _fixed) {
      c.addListener(_changed);
    }
  }

  @override
  void dispose() {
    for (final c in [
      ..._fixed,
      ..._categoryPrices.values,
      ..._addOns.values,
      for (final s in _steps) s.percent,
    ]) {
      c.dispose();
    }
    for (final t in _tiers) {
      t.dispose();
    }
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  TextEditingController _watched(String text) =>
      TextEditingController(text: text)..addListener(_changed);

  String _amount(int? cents) => cents == null ? '' : amountText(cents);

  void _start(Map<String, dynamic> templateMoney) {
    if (_saved != null) return;
    final s = MoneySettings.fromMaps(_event.settings['money'], templateMoney);
    _saved = s;
    for (final e in s.byCategory.entries) {
      _categoryPrices[e.key] = _watched(amountText(e.value));
    }
    for (final e in s.addOns.entries) {
      _addOns[e.key] = _watched(amountText(e.value));
    }
    _uncategorised.text = _amount(s.uncategorised);
    _perGroup.text = _amount(s.perGroup);
    _groupCap.text = _amount(s.groupCap);
    for (final t in s.tiers) {
      final draft = _TierDraft(
        _nextId++,
        until: t.until,
        name: t.label.en,
        nameGu: t.label.gu ?? '',
      );
      draft.name.addListener(_changed);
      draft.nameGu.addListener(_changed);
      for (final e in t.byCategory.entries) {
        draft.prices[e.key] = _watched(amountText(e.value));
      }
      _tiers.add(draft);
    }
    _methods = {...s.methods};
    _zelleTo.text = s.zelleTo;
    _zelleName.text = s.zelleName;
    _checkPayee.text = s.checkPayee;
    _checkAddress.text = s.checkAddress;
    _processingHelp = s.processingHelp;
    _paymentToConfirm = s.paymentToConfirm;
    _payBy = s.payBy;
    _partPayments = s.partPayments;
    _partMinimum.text = s.partMinimum == 0 ? '' : amountText(s.partMinimum);
    _donation = s.donation;
    _donationHeading.text = s.donationHeading?.en ?? '';
    _donationHeadingGu.text = s.donationHeading?.gu ?? '';
    _donationNote.text = s.donationNote?.en ?? '';
    _donationNoteGu.text = s.donationNote?.gu ?? '';
    _suggested.text = s.suggested.map(amountText).join(', ');
    final policy = s.refundPolicy;
    _refundOn = policy != null;
    _keepCardFee = policy?.keepCardFee ?? false;
    _refundAfter.text = policy == null ? '' : '${policy.afterPercent}';
    for (final step in policy?.steps ?? const <RefundStep>[]) {
      _steps.add(
        _StepDraft(_nextId++, until: step.until, percent: '${step.percent}')
          ..percent.addListener(_changed),
      );
    }
    _legalName.text = s.legalName;
    _address.text = s.address;
    _ein.text = s.ein;
    _charity = s.charity501c3;
    _prefix.text = s.prefix;
    _savedSignature = _signature;
  }

  /// Everything the screen holds, so any edit, even one not yet valid,
  /// counts as a change.
  String get _signature => [
    for (final e in _categoryPrices.entries) '${e.key}=${e.value.text}',
    for (final e in _addOns.entries) '${e.key}=${e.value.text}',
    for (final c in _fixed) c.text,
    for (final t in _tiers) ...[
      t.until,
      t.name.text,
      t.nameGu.text,
      for (final e in t.prices.entries) '${e.key}=${e.value.text}',
    ],
    for (final s in _steps) '${s.until}:${s.percent.text}',
    [for (final m in _methods) m.name]..sort(),
    _processingHelp,
    _paymentToConfirm,
    _payBy,
    _partPayments,
    _donation,
    _refundOn,
    _keepCardFee,
    _charity,
  ].join('|');

  bool get _dirty => _saved != null && _signature != _savedSignature;

  bool get _gujarati => _event.languages.contains('gu');

  static String? _orNull(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  LocalText? _text(TextEditingController en, TextEditingController gu) {
    final e = en.text.trim();
    return e.isEmpty ? null : LocalText(e, gu: _orNull(gu));
  }

  /// A typed amount that is not one; empty is fine.
  bool _badAmount(TextEditingController c) =>
      c.text.trim().isNotEmpty && parseAmount(c.text) == null;

  int? _cents(TextEditingController c) =>
      c.text.trim().isEmpty ? null : parseAmount(c.text);

  Map<String, int> _amounts(Map<String, TextEditingController> controllers) => {
    for (final e in controllers.entries) e.key: ?_cents(e.value),
  };

  List<int>? get _suggestedAmounts {
    final parts = [
      for (final p in _suggested.text.split(','))
        if (p.trim().isNotEmpty) p.trim(),
    ];
    final amounts = [for (final p in parts) parseAmount(p)];
    if (amounts.length > 6 || amounts.any((a) => a == null || a == 0)) {
      return null;
    }
    return amounts.nonNulls.toList();
  }

  int? _percent(TextEditingController c) {
    final n = int.tryParse(c.text.trim());
    return n == null || n < 0 || n > 100 ? null : n;
  }

  /// The settings as the screen shows them; fields that are not valid yet
  /// are left out and flagged by [_fieldProblems].
  MoneySettings get _current => MoneySettings(
    byCategory: _amounts(_categoryPrices),
    uncategorised: _cents(_uncategorised),
    perGroup: _cents(_perGroup),
    groupCap: _cents(_groupCap),
    tiers: [
      for (final t in _tiers)
        if (t.until case final until?)
          PriceTier(
            until: until,
            label: LocalText(t.name.text.trim(), gu: _orNull(t.nameGu)),
            byCategory: _amounts(t.prices),
          ),
    ],
    addOns: _amounts(_addOns),
    methods: _methods,
    zelleTo: _zelleTo.text,
    zelleName: _zelleName.text,
    checkPayee: _checkPayee.text,
    checkAddress: _checkAddress.text,
    processingHelp: _processingHelp,
    paymentToConfirm: _paymentToConfirm,
    payBy: _payBy,
    partPayments: _partPayments,
    partMinimum: _cents(_partMinimum) ?? 0,
    donation: _donation,
    donationHeading: _text(_donationHeading, _donationHeadingGu),
    donationNote: _text(_donationNote, _donationNoteGu),
    suggested: _suggestedAmounts ?? const [],
    refundPolicy: _refundOn
        ? RefundPolicy(
            steps: [
              for (final s in _steps)
                if (s.until case final until?)
                  RefundStep(until: until, percent: _percent(s.percent) ?? -1),
            ],
            afterPercent: _percent(_refundAfter) ?? -1,
            keepCardFee: _keepCardFee,
          )
        : null,
    legalName: _legalName.text,
    address: _address.text,
    ein: _ein.text,
    charity501c3: _charity,
    prefix: _prefix.text,
  );

  /// Whether a field the model cannot see is not valid yet.
  bool get _fieldProblems =>
      [
        ..._categoryPrices.values,
        ..._addOns.values,
        _uncategorised,
        _perGroup,
        _groupCap,
        _partMinimum,
        for (final t in _tiers) ...t.prices.values,
      ].any(_badAmount) ||
      _suggestedAmounts == null ||
      _tiers.any((t) => t.until == null) ||
      (_refundOn &&
          (_steps.any((s) => s.until == null || _percent(s.percent) == null) ||
              _percent(_refundAfter) == null));

  Future<void> _save(MoneySettingsStrings s) async {
    setState(() => _tried = true);
    final current = _current;
    if (_fieldProblems || current.problems.isNotEmpty) {
      setState(() => _error = s.fixProblems);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(memberCallsProvider)
          .saveMoneySettings(eventId: _event.id, settings: current);
      if (!mounted) return;
      setState(() {
        _saved = current;
        _savedSignature = _signature;
        _tried = false;
      });
      messenger.showSnackBar(SnackBar(content: Text(s.saved)));
    } catch (e, st) {
      if (!mounted) return;
      final reason = e is FirebaseFunctionsException && e.details is Map
          ? (e.details as Map)['reason']
          : null;
      setState(
        () => _error = reason == 'stripeNotReady'
            ? s.stripeNotReady
            : userMessageFor(
                e,
                stackTrace: st,
                strings: context.strings.errors,
                fallback: s.saveFailed,
              ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _addTier(List<EventCategory> categories) => setState(() {
    final draft = _TierDraft(_nextId++);
    draft.name.addListener(_changed);
    draft.nameGu.addListener(_changed);
    _tiers.add(draft);
  });

  void _removeTier(_TierDraft t) => setState(() {
    _tiers.remove(t);
    t.dispose();
  });

  void _addStep() => setState(
    () => _steps.add(_StepDraft(_nextId++)..percent.addListener(_changed)),
  );

  void _removeStep(_StepDraft step) => setState(() {
    _steps.remove(step);
    step.percent.dispose();
  });

  /// A chosen calendar day as the end of that day in the event's zone.
  DateTime _endOfDay(DateTime day) => eventLocalToUtc(
    day.year,
    day.month,
    day.day,
    _event.timeZone,
    hour: 23,
    minute: 59,
  );

  @override
  Widget build(BuildContext context) {
    final s = context.strings.moneySettings;
    final words = _event.wordsIn(context.languageCode);
    final me = ref.watch(currentUserIdProvider) ?? '';
    final canEdit = _event.can(me, 'money.refund');
    // The Stripe account is read with money.read (#329); without it the
    // status is not shown, and the server still refuses what needs Ready.
    final readsMoney = _event.can(me, 'money.read');
    final stripe = readsMoney
        ? ref.watch(stripeStatusProvider(_event.id)).value ??
              StripeStatus.notConnected
        : StripeStatus.notConnected;
    final connected =
        readsMoney &&
        (ref.watch(stripeConnectedProvider(_event.id)).value ?? false);
    final canOpen = canEdit || _event.can(me, 'event.manage');

    Widget scaffold(Widget body, {Widget? bottom}) => PopScope(
      canPop: !_dirty || _busy,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final router = GoRouter.of(context);
        if (await confirmDiscard(context) && mounted) {
          setState(() => _savedSignature = _signature);
          if (router.canPop()) {
            router.pop();
          } else {
            router.go('/dashboard/event/${_event.id}/settings');
          }
        }
      },
      child: AdminScaffold(title: s.title, body: body, bottom: bottom),
    );

    if (!canOpen) return scaffold(const NoAccessView());
    if (!moneyCurrencySupported(_event.currency)) {
      return scaffold(
        AdminList(
          listKey: const Key('money.settings.body'),
          children: [
            AdminNote(
              s.unsupported(_event.currency),
              key: const Key('money.settings.unsupported'),
              icon: CpIcons.statusInfo,
            ),
          ],
        ),
      );
    }

    final catalogue = ref.watch(templateCatalogueProvider);
    if (catalogue.isLoading && !catalogue.hasValue) {
      return scaffold(
        CpLoadingState.rows(
          key: const Key('money.settings.loading'),
          semanticLabel: s.title,
        ),
      );
    }
    _start(
      catalogue.value
              ?.where((t) => t.id == _event.templateId)
              .firstOrNull
              ?.money ??
          const {},
    );

    final cp = context.cp;
    final enabled = canEdit && !_busy;
    final categories = categoriesOf(_event.settings);
    final sessions = _event.isModuleOn('schedule')
        ? ref.watch(sessionListProvider(_event.id)).value ??
              const <SessionModel>[]
        : const <SessionModel>[];
    final group = words.one('group').toLowerCase();
    final groups = words.other('group');
    final dateFormat = DateFormat.yMMMEd();
    final current = _current;
    final problems = _tried ? current.problems : const <MoneyProblem>{};
    String? amountError(TextEditingController c) =>
        _tried && _badAmount(c) ? s.amountInvalid : null;
    String? percentError(TextEditingController c) =>
        _tried && _percent(c) == null ? s.percentInvalid : null;

    Widget card(List<Widget> children) => CpCard(
      padding: EdgeInsets.all(cp.space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: cp.space.lg,
        children: children,
      ),
    );

    Widget switches(List<Widget> rows) => CpCard(
      padding: EdgeInsets.symmetric(
        horizontal: cp.space.lg,
        vertical: cp.space.xs,
      ),
      child: Column(children: rows),
    );

    Widget amountField(
      String key,
      String label,
      TextEditingController c, {
      String? help,
    }) => CpTextField(
      fieldKey: Key('money.settings.$key'),
      label: label,
      help: help,
      controller: c,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      error: amountError(c),
    );

    Widget textField(
      String key,
      String label,
      TextEditingController c, {
      String? help,
      String? error,
      int maxLines = 1,
    }) => CpTextField(
      fieldKey: Key('money.settings.$key'),
      label: label,
      help: help,
      controller: c,
      enabled: enabled,
      maxLines: maxLines,
      keyboardType: maxLines > 1 ? TextInputType.multiline : null,
      error: error,
    );

    Widget dateField(
      String key,
      String label,
      DateTime? value,
      ValueChanged<DateTime?> onChanged, {
      String? help,
      String? placeholder,
      String? error,
    }) => CpDateField(
      fieldKey: Key('money.settings.$key'),
      clearKey: Key('money.settings.$key.clear'),
      label: label,
      help: help,
      placeholder: placeholder ?? s.chooseDate,
      clearLabel: s.clear,
      enabled: enabled,
      value: value == null ? null : _event.inZone(value),
      format: dateFormat.format,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      error: error,
      onChanged: (day) => onChanged(day == null ? null : _endOfDay(day)),
    );

    CpSwitchRow method(MoneyMethod m, String title, String help) => CpSwitchRow(
      key: Key('money.settings.method.${m.name}'),
      title: title,
      help: help,
      value: _methods.contains(m),
      onChanged: enabled
          ? (on) => setState(
              () =>
                  _methods = on ? {..._methods, m} : ({..._methods}..remove(m)),
            )
          : null,
    );

    CpSwitchRow toggle(
      String key,
      String title,
      String help,
      bool value,
      void Function(bool) set, {
      bool allowed = true,
    }) => CpSwitchRow(
      key: Key('money.settings.$key'),
      title: title,
      help: help,
      value: value,
      onChanged: enabled && allowed ? (on) => setState(() => set(on)) : null,
    );

    return scaffold(
      bottom: canEdit
          ? AdminSaveBar(
              child: CpButton(
                key: const Key('money.settings.save'),
                label: s.save,
                busy: _busy,
                onPressed: _dirty && !_busy ? () => _save(s) : null,
              ),
            )
          : null,
      AdminList(
        listKey: const Key('money.settings.body'),
        children: [
          AdminNote(s.intro(_event.currency, groups)),
          if (!canEdit)
            AdminNote(
              s.readOnly,
              key: const Key('money.settings.readOnly'),
              icon: CpIcons.lock,
            ),
          if (_error != null)
            AdminNote(
              _error!,
              key: const Key('money.settings.error'),
              icon: CpIcons.statusInfo,
            ),
          CpSectionHeader(title: s.cardHeading),
          // The event's Stripe account (#329), live for money.read.
          StripeAccountCard(
            event: _event,
            status: readsMoney ? stripe : null,
            connected: connected,
          ),
          CpSectionHeader(title: s.pricesHeading),
          card([
            Text(
              s.pricesHelp,
              style: cp.type.bodySmall.copyWith(color: cp.colors.textMuted),
            ),
            for (final c in categories)
              amountField(
                'price.${c.id}',
                s.pricePer(c.name),
                _categoryPrices.putIfAbsent(c.id, () => _watched('')),
              ),
            amountField(
              'price.uncategorised',
              s.priceNoCategory(words.one('category').toLowerCase()),
              _uncategorised,
              help: s.priceNoCategoryHelp(words.one('category').toLowerCase()),
            ),
            amountField(
              'price.perGroup',
              s.pricePerGroup(group),
              _perGroup,
              help: s.pricePerGroupHelp,
            ),
            amountField(
              'price.groupCap',
              s.groupCap(group),
              _groupCap,
              help: s.groupCapHelp(group),
            ),
          ]),
          CpSectionHeader(title: s.tiersHeading),
          AdminNote(s.tiersHelp),
          for (final (i, t) in _tiers.indexed)
            card([
              textField(
                'tier.$i.name',
                s.tierName,
                t.name,
                error: _tried && t.name.text.trim().isEmpty
                    ? s.tierNameMissing
                    : null,
              ),
              if (_gujarati)
                textField(
                  'tier.$i.name.gu',
                  context.strings.registrationSettings.inGujarati(s.tierName),
                  t.nameGu,
                ),
              dateField(
                'tier.$i.until',
                s.tierUntil,
                t.until,
                (v) => setState(() => t.until = v),
                error: _tried && t.until == null
                    ? s.chooseDate
                    : problems.contains(MoneyProblem.tierOrder)
                    ? s.tierOrder
                    : null,
              ),
              for (final c in categories)
                amountField(
                  'tier.$i.price.${c.id}',
                  s.tierPrice(c.name),
                  t.prices.putIfAbsent(c.id, () => _watched('')),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: CpButton.text(
                  key: Key('money.settings.tier.$i.remove'),
                  label: s.removeTier,
                  onPressed: enabled ? () => _removeTier(t) : null,
                ),
              ),
            ]),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: CpButton.secondary(
              key: const Key('money.settings.tier.add'),
              label: s.addTier,
              icon: CpIcons.actionAdd,
              onPressed: enabled && _tiers.length < 10
                  ? () => _addTier(categories)
                  : null,
            ),
          ),
          if (sessions.isNotEmpty) ...[
            CpSectionHeader(title: s.addOnsHeading(words.one('session'))),
            card([
              Text(
                s.addOnsHelp(words.one('session').toLowerCase()),
                style: cp.type.bodySmall.copyWith(color: cp.colors.textMuted),
              ),
              for (final session in sessions)
                amountField(
                  'addOn.${session.id}',
                  session.title,
                  _addOns.putIfAbsent(session.id, () => _watched('')),
                ),
            ]),
          ],
          CpSectionHeader(title: s.methodsHeading),
          switches([
            CpSwitchRow(
              key: const Key('money.settings.method.card'),
              title: s.card,
              help: s.cardHelp,
              value: _methods.contains(MoneyMethod.card),
              onChanged: enabled
                  ? (on) => setState(
                      () => _methods = on
                          ? {..._methods, MoneyMethod.card}
                          : ({..._methods}..remove(MoneyMethod.card)),
                    )
                  : null,
            ),
            // Card is offered only with a Ready account.
            if (stripe != StripeStatus.ready)
              Padding(
                padding: EdgeInsets.only(bottom: cp.space.sm),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: CpTag(
                    key: const Key('money.settings.method.card.unavailable'),
                    label: s.notAvailable,
                    tone: CpTagTone.quiet,
                    icon: CpIcons.statusInfo,
                  ),
                ),
              ),
            method(MoneyMethod.zelle, s.zelle, s.zelleHelp(groups)),
            method(MoneyMethod.check, s.check, s.checkHelp(groups)),
            method(MoneyMethod.cash, s.cash, s.cashHelp(groups)),
            method(MoneyMethod.atCheckIn, s.atCheckIn, s.atCheckInHelp(group)),
          ]),
          if (_methods.contains(MoneyMethod.zelle))
            card([
              textField(
                'zelle.to',
                s.zelleTo,
                _zelleTo,
                error: problems.contains(MoneyProblem.zelleDetails)
                    ? s.zelleMissing
                    : null,
              ),
              textField('zelle.name', s.zelleName, _zelleName),
            ]),
          if (_methods.contains(MoneyMethod.check))
            card([
              textField(
                'check.payee',
                s.checkPayee,
                _checkPayee,
                error: problems.contains(MoneyProblem.checkDetails)
                    ? s.checkMissing
                    : null,
              ),
              textField(
                'check.address',
                s.checkAddress,
                _checkAddress,
                maxLines: 3,
              ),
            ]),
          switches([
            toggle(
              'processingHelp',
              s.processingHelp,
              s.processingHelpHelp,
              _processingHelp,
              (on) => _processingHelp = on,
            ),
          ]),
          CpSectionHeader(title: s.payingHeading),
          switches([
            // Turning it on needs a Ready Stripe account (Req 25b);
            // turning it off is always allowed.
            toggle(
              'paymentToConfirm',
              s.paymentToConfirm,
              s.paymentToConfirmHelp,
              _paymentToConfirm,
              (on) => _paymentToConfirm = on,
              allowed: _paymentToConfirm || stripe == StripeStatus.ready,
            ),
            toggle(
              'partPayments',
              s.partPayments,
              s.partPaymentsHelp(groups),
              _partPayments,
              (on) => _partPayments = on,
            ),
          ]),
          card([
            if (_partPayments)
              CpTextField(
                fieldKey: const Key('money.settings.partMinimum'),
                label: s.partMinimum,
                controller: _partMinimum,
                enabled: enabled,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                error:
                    amountError(_partMinimum) ??
                    (problems.contains(MoneyProblem.partMinimum)
                        ? s.partMinimumMissing
                        : null),
              ),
            dateField(
              'payBy',
              s.payBy,
              _payBy,
              (v) => setState(() => _payBy = v),
              help: s.payByHelp,
              placeholder: s.noPayBy,
            ),
          ]),
          CpSectionHeader(title: s.donationHeading),
          switches([
            toggle(
              'donation',
              s.donationOn,
              s.donationOnHelp,
              _donation,
              (on) => _donation = on,
            ),
          ]),
          if (_donation)
            card([
              textField(
                'donation.heading',
                s.donationTitle,
                _donationHeading,
                error: problems.contains(MoneyProblem.donationHeading)
                    ? s.donationHeadingMissing
                    : null,
              ),
              if (_gujarati)
                textField(
                  'donation.heading.gu',
                  context.strings.registrationSettings.inGujarati(
                    s.donationTitle,
                  ),
                  _donationHeadingGu,
                ),
              textField(
                'donation.note',
                s.donationNote,
                _donationNote,
                maxLines: 3,
              ),
              if (_gujarati)
                textField(
                  'donation.note.gu',
                  context.strings.registrationSettings.inGujarati(
                    s.donationNote,
                  ),
                  _donationNoteGu,
                  maxLines: 3,
                ),
              textField(
                'donation.suggested',
                s.suggested,
                _suggested,
                help: s.suggestedHelp,
                error: _tried && _suggestedAmounts == null
                    ? s.suggestedInvalid
                    : null,
              ),
            ]),
          CpSectionHeader(title: s.refundHeading),
          switches([
            toggle(
              'refund',
              s.refundOn,
              s.refundOnHelp,
              _refundOn,
              (on) => _refundOn = on,
            ),
          ]),
          if (_refundOn) ...[
            for (final (i, step) in _steps.indexed)
              card([
                dateField(
                  'refund.$i.until',
                  s.tierUntil,
                  step.until,
                  (v) => setState(() => step.until = v),
                  error: _tried && step.until == null
                      ? s.chooseDate
                      : problems.contains(MoneyProblem.refundOrder)
                      ? s.refundOrder
                      : null,
                ),
                CpTextField(
                  fieldKey: Key('money.settings.refund.$i.percent'),
                  label: s.refundPercent,
                  controller: step.percent,
                  enabled: enabled,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  error: percentError(step.percent),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: CpButton.text(
                    key: Key('money.settings.refund.$i.remove'),
                    label: s.removeRefundStep,
                    onPressed: enabled ? () => _removeStep(step) : null,
                  ),
                ),
              ]),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: CpButton.secondary(
                key: const Key('money.settings.refund.add'),
                label: s.addRefundStep,
                icon: CpIcons.actionAdd,
                onPressed: enabled && _steps.length < 10 ? _addStep : null,
              ),
            ),
            card([
              CpTextField(
                fieldKey: const Key('money.settings.refund.after'),
                label: s.refundAfter,
                controller: _refundAfter,
                enabled: enabled,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                error: percentError(_refundAfter),
              ),
            ]),
            switches([
              toggle(
                'refund.keepCardFee',
                s.keepCardFee,
                s.keepCardFeeHelp,
                _keepCardFee,
                (on) => _keepCardFee = on,
              ),
            ]),
          ],
          CpSectionHeader(title: s.receiptHeading),
          card([
            textField(
              'receipt.legalName',
              s.legalName,
              _legalName,
              error: problems.contains(MoneyProblem.charityDetails)
                  ? s.charityMissing
                  : null,
            ),
            textField('receipt.address', s.orgAddress, _address, maxLines: 3),
            textField(
              'receipt.ein',
              s.ein,
              _ein,
              help: s.einHelp,
              error: problems.contains(MoneyProblem.ein) ? s.einInvalid : null,
            ),
            textField(
              'receipt.prefix',
              s.prefix,
              _prefix,
              help: s.prefixHelp,
              error: problems.contains(MoneyProblem.prefix)
                  ? s.prefixInvalid
                  : null,
            ),
          ]),
          switches([
            toggle(
              'receipt.charity',
              s.charity,
              s.charityHelp,
              _charity,
              (on) => _charity = on,
            ),
          ]),
        ],
      ),
    );
  }
}
