import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/format/event_time.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/core/widgets/content_max_width.dart';
import 'package:crewpoint_app/app/core/widgets/language_switch.dart';
import 'package:crewpoint_app/app/features/participants/presentation/widgets/answer_input.dart';
import 'package:crewpoint_app/app/features/registration/application/rsvp_provider.dart';
import 'package:crewpoint_app/app/features/registration/domain/public_event.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart';

const _k = 'rsvp';

/// A personal RSVP link, `/r/:token` (Spec #233 Req 13, 13a, 47-49; #252),
/// outside the signed-in shell and needing no account: the party's invited
/// guests by name, each Yes, No or Maybe with the form's questions while
/// coming or maybe, extra guests up to the party's allowance (by name, or
/// "Guest of …" when unknown) and the party's own questions. One person
/// answers for everyone, and answers change until the deadline; after it
/// they show without changing. A wrong or turned-off link says only that
/// the invitation is no longer valid.
class RsvpScreen extends ConsumerStatefulWidget {
  const RsvpScreen({super.key, required this.token});

  final String token;

  @override
  ConsumerState<RsvpScreen> createState() => _RsvpScreenState();
}

class _RsvpScreenState extends ConsumerState<RsvpScreen> {
  RsvpView? _view;
  RsvpDraft? _draft;
  List<String> _problems = const [];
  bool _tried = false;
  bool _busy = false;
  RsvpSaved? _saved;

  void _edit(RsvpDraft Function(RsvpDraft d) change) => setState(() {
    _draft = change(_draft!);
    _saved = null;
    if (_tried) _problems = _draft!.problems(_view!);
  });

  bool _problem(String key) => _tried && _problems.contains(key);

  /// An answer other than Yes takes that guest's extra guests with it, so
  /// it asks first when there are any.
  Future<void> _answer(RsvpGuest guest, RsvpAnswer answer) async {
    final extras = answer == RsvpAnswer.yes
        ? 0
        : _draft!.extras.where((e) => e.guestOf == guest.id).length;
    if (extras > 0) {
      final strings = context.strings.rsvp;
      final sure = await showDialog<bool>(
        context: context,
        builder: (dialog) => CpDialog(
          title: strings.dropExtrasTitle(guest.name),
          message: strings.dropExtrasBody(guest.name, extras),
          actions: [
            CpButton.text(
              key: const Key('$_k.dropExtras.keep'),
              label: strings.dropExtrasKeep,
              onPressed: () => Navigator.of(dialog).pop(false),
            ),
            CpButton.destructive(
              key: const Key('$_k.dropExtras.confirm'),
              label: strings.dropExtrasConfirm,
              onPressed: () => Navigator.of(dialog).pop(true),
            ),
          ],
        ),
      );
      if (sure != true || !mounted) return;
    }
    _edit((d) => d.answer(guest.id, answer));
  }

  Future<void> _save() async {
    final view = _view!;
    final strings = context.strings.rsvp;
    setState(() {
      _tried = true;
      _problems = _draft!.problems(view);
    });
    if (_problems.isNotEmpty) return;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    setState(() => _busy = true);
    try {
      final saved = await ref
          .read(memberCallsProvider)
          .saveRsvp(
            _draft!.toSaveMap(
              token: widget.token,
              view: view,
              unnamed: strings.guestOf,
            ),
          );
      if (!mounted) return;
      setState(() {
        _saved = saved;
        _tried = false;
        _problems = const [];
      });
      // Saved extras come back with their IDs.
      ref.invalidate(rsvpProvider(widget.token));
    } on FirebaseFunctionsException catch (e) {
      if (!mounted) return;
      final details = e.details;
      final reason = details is Map ? details['reason'] : null;
      final problems = details is Map ? details['problems'] : null;
      if (reason == 'invalid' && problems is List) {
        setState(() => _problems = [...problems.whereType<String>()]);
      } else if (reason == 'invalid' ||
          reason == 'closed' ||
          reason == 'notOpen') {
        ref.invalidate(rsvpProvider(widget.token));
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              reason == 'rateLimited'
                  ? strings.rateLimited
                  : strings.saveFailed,
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(strings.saveFailed)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addExtra() async {
    final view = _view!;
    final coming = [
      for (final g in view.invited)
        if (_draft!.answers[g.id] == RsvpAnswer.yes) g,
    ];
    if (coming.isEmpty) return;
    final host = coming.length == 1
        ? coming.single
        : await showCpSheet<RsvpGuest>(
            context: context,
            title: context.strings.rsvp.whoseGuest,
            builder: (sheet) => CpRowGroup(
              children: [
                for (final g in coming)
                  CpListRow(
                    key: Key('$_k.extras.host.${g.id}'),
                    title: g.name,
                    onTap: () => Navigator.of(sheet).pop(g),
                  ),
              ],
            ),
          );
    if (host != null) _edit((d) => d.addExtra(host.id));
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.rsvp;
    final cp = context.cp;
    final page = ref.watch(rsvpProvider(widget.token));
    // A fresh view (first load, or after saving) restarts the form from
    // what was saved.
    final view = page.value;
    if (view != null && !identical(view, _view)) {
      _view = view;
      _draft = RsvpDraft.from(view);
    }

    Widget frame(List<Widget> children, {Widget? bar}) => Scaffold(
      backgroundColor: cp.colors.background,
      bottomNavigationBar: bar,
      body: SafeArea(
        child: ListView(
          key: const Key('$_k.body'),
          padding: EdgeInsets.fromLTRB(
            cp.space.lg,
            cp.space.md,
            cp.space.lg,
            cp.space.xxl,
          ),
          children: [
            ContentMaxWidth(
              maxWidth: cp.sizes.phoneColumn,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: cp.space.lg,
                children: [
                  const Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: LanguageSwitch(keyPrefix: '$_k.language'),
                  ),
                  ...children,
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (view == null) {
      return page.when(
        data: (_) => frame(const []),
        loading: () => frame([
          CpLoadingState.rows(
            key: const Key('$_k.loading'),
            semanticLabel: strings.loading,
          ),
        ]),
        error: (error, _) {
          final code = error is FirebaseFunctionsException ? error.code : null;
          if (code == 'not-found') {
            return frame([
              CpEmptyState(
                key: const Key('$_k.invalid'),
                icon: CpIcons.inviteOff,
                title: strings.invalid,
                message: strings.invalidHelp,
              ),
            ]);
          }
          return frame([
            CpErrorState(
              key: Key(
                code == 'resource-exhausted' ? '$_k.rateLimited' : '$_k.error',
              ),
              title: code == 'resource-exhausted'
                  ? strings.rateLimited
                  : strings.failed,
              message: code == 'resource-exhausted' ? null : strings.failedHelp,
              retryLabel: strings.retry,
              retryKey: const Key('$_k.retry'),
              onRetry: () => ref.invalidate(rsvpProvider(widget.token)),
            ),
          ]);
        },
      );
    }

    if (view.state == PublicEventState.notOpen) {
      return frame([
        CpEmptyState(
          key: const Key('$_k.notOpen'),
          icon: CpIcons.notOpenYet,
          title: strings.notOpen,
          message: strings.notOpenHelp,
        ),
      ]);
    }

    final draft = _draft!;
    final editable = view.editable;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final language = Localizations.localeOf(context).languageCode;
    final event = view.event;
    final deadline = event.deadline == null
        ? null
        : DateFormat.yMMMEd(
            locale,
          ).add_jm().format(inEventZone(event.deadline!, event.timeZone));
    final contactLine = event.contactLine == null
        ? null
        : (language == 'gu' ? event.contactLine!.gu : null) ??
              event.contactLine!.en;
    final anyoneComing = draft.answers.values.contains(RsvpAnswer.yes);
    final saved = _saved;
    final canAdd =
        editable && anyoneComing && draft.extras.length < view.extraGuests;

    return frame(
      [
        CpCard(
          padding: EdgeInsets.all(cp.space.lg),
          key: const Key('$_k.header'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: cp.space.sm,
            children: [
              Text(
                event.titleIn(context.languageCode),
                style: cp.type.headlineSmall,
              ),
              if (_dates(event, locale).isNotEmpty)
                Text(_dates(event, locale), style: cp.type.bodyMedium),
              Text(strings.heading(view.groupName), style: cp.type.titleMedium),
              Text(
                editable
                    ? deadline == null
                          ? strings.intro
                          : strings.introUntil(deadline)
                    : strings.closed,
                key: Key(editable ? '$_k.intro' : '$_k.closed'),
                style: cp.type.bodyMedium,
              ),
              if (!editable && contactLine != null)
                Text(contactLine, style: cp.type.bodyMedium),
            ],
          ),
        ),
        if (saved != null)
          CpCard(
            padding: EdgeInsets.all(cp.space.lg),
            key: const Key('$_k.saved'),
            child: Row(
              spacing: cp.space.sm,
              children: [
                Icon(CpIcons.statusDone, color: cp.colors.done),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(strings.saved, style: cp.type.titleSmall),
                      Text(
                        strings.coming(saved.yes, saved.maybe),
                        style: cp.type.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (_tried && _problems.isNotEmpty)
          Semantics(
            liveRegion: true,
            child: Text(
              strings.problems(_problems.length),
              key: const Key('$_k.problems'),
              style: cp.type.bodyMedium.copyWith(color: cp.colors.overdue),
            ),
          ),
        for (final guest in view.invited)
          _GuestCard(
            guest: guest,
            view: view,
            draft: draft,
            editable: editable,
            problem: _problem,
            onAnswer: (a) => _answer(guest, a),
            onChanged: (fieldId, v) =>
                _edit((d) => d.setAnswer(guest.id, fieldId, v)),
          ),
        if (view.extraGuests > 0 || draft.extras.isNotEmpty) ...[
          CpSectionHeader(
            title: strings.extrasHeading,
            actionLabel: canAdd ? strings.addExtra : null,
            actionKey: const Key('$_k.extras.add'),
            onAction: canAdd ? _addExtra : null,
          ),
          Text(
            editable && !anyoneComing && draft.extras.isEmpty
                ? strings.extrasNeedYes
                : strings.extrasAllowed(view.extraGuests),
            style: cp.type.bodyMedium,
          ),
          if (_problem('extras'))
            Text(
              strings.tooManyExtras(view.extraGuests),
              key: const Key('$_k.extras.tooMany'),
              style: cp.type.bodyMedium.copyWith(color: cp.colors.overdue),
            ),
          for (var i = 0; i < draft.extras.length; i++)
            _ExtraCard(
              key: ObjectKey(draft.extras[i].tag),
              index: i,
              view: view,
              draft: draft,
              editable: editable,
              problem: _problem,
              onName: (name) => _edit((d) => d.setExtraName(i, name)),
              onChanged: (fieldId, v) =>
                  _edit((d) => d.setExtraAnswer(i, fieldId, v)),
              onRemove: () => _edit((d) => d.removeExtra(i)),
            ),
        ],
        if (view.groupFields.isNotEmpty) ...[
          CpSectionHeader(title: strings.groupQuestions),
          CpCard(
            padding: EdgeInsets.all(cp.space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: cp.space.md,
              children: [
                for (final q in view.groupFields)
                  AnswerInput(
                    language: context.languageCode,
                    key: Key('$_k.group.${q.id}'),
                    field: q,
                    value: draft.groupAnswers[q.id],
                    keyPrefix: '$_k.group',
                    showError: _problem('group.${q.id}'),
                    onChanged: editable
                        ? (v) => _edit((d) => d.setGroupAnswer(q.id, v))
                        : (_) {},
                  ),
              ],
            ),
          ),
        ],
      ],
      bar: editable
          ? CpSaveBar(
              child: CpButton(
                key: const Key('$_k.save'),
                label: strings.save,
                expand: true,
                busy: _busy,
                onPressed: _busy ? null : _save,
              ),
            )
          : null,
    );
  }

  static String _dates(PublicEvent e, String locale) {
    final start = e.startDate;
    if (start == null) return '';
    final zone = e.dateOnly ? 'UTC' : e.timeZone;
    final format = e.dateOnly
        ? DateFormat.yMMMEd(locale)
        : DateFormat.yMMMEd(locale).add_jm();
    String day(DateTime d) => format.format(inEventZone(d, zone));
    final end = e.endDate;
    return end == null || end == start
        ? day(start)
        : '${day(start)} – ${day(end)}';
  }
}

/// One invited guest: their answer, and their questions while coming or
/// maybe.
class _GuestCard extends StatelessWidget {
  const _GuestCard({
    required this.guest,
    required this.view,
    required this.draft,
    required this.editable,
    required this.problem,
    required this.onAnswer,
    required this.onChanged,
  });

  final RsvpGuest guest;
  final RsvpView view;
  final RsvpDraft draft;
  final bool editable;
  final bool Function(String key) problem;
  final ValueChanged<RsvpAnswer> onAnswer;
  final void Function(String fieldId, Object? value) onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.rsvp;
    final cp = context.cp;
    final answer = draft.answers[guest.id];
    final label = switch (answer) {
      RsvpAnswer.yes => strings.yes,
      RsvpAnswer.no => strings.no,
      RsvpAnswer.maybe => strings.maybe,
      null => strings.notAnswered,
    };
    return CpCard(
      padding: EdgeInsets.all(cp.space.lg),
      key: Key('$_k.guest.${guest.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: cp.space.md,
        children: [
          if (editable)
            CpChoiceChips<RsvpAnswer>(
              label: strings.willCome(guest.name),
              choices: [
                for (final a in RsvpAnswer.values)
                  CpChoice(a, switch (a) {
                    RsvpAnswer.yes => strings.yes,
                    RsvpAnswer.no => strings.no,
                    RsvpAnswer.maybe => strings.maybe,
                  }, key: Key('$_k.guest.${guest.id}.${a.name}')),
              ],
              selected: {?answer},
              required: true,
              onChanged: (chosen) {
                if (chosen.isNotEmpty) onAnswer(chosen.first);
              },
            )
          else
            Row(
              spacing: cp.space.sm,
              children: [
                Expanded(child: Text(guest.name, style: cp.type.titleMedium)),
                CpTag(
                  key: Key('$_k.guest.${guest.id}.answer'),
                  label: label,
                  icon: answer == RsvpAnswer.yes
                      ? CpIcons.statusDone
                      : answer == null
                      ? CpIcons.circleOutlined
                      : CpIcons.statusInfo,
                  tone: answer == RsvpAnswer.yes
                      ? CpTagTone.accent
                      : CpTagTone.quiet,
                ),
              ],
            ),
          if (draft.asked(guest.id))
            for (final q in draft.questionsFor(view, guest.id))
              AnswerInput(
                language: context.languageCode,
                key: Key('$_k.guest.${guest.id}.${q.id}'),
                field: q,
                value: draft.people[guest.id]?[q.id],
                keyPrefix: '$_k.guest.${guest.id}',
                showError: problem('people.${guest.id}.${q.id}'),
                onChanged: editable ? (v) => onChanged(q.id, v) : (_) {},
              ),
        ],
      ),
    );
  }
}

/// One extra guest: their name (blank for "Guest of …"), questions and
/// Remove.
class _ExtraCard extends StatefulWidget {
  const _ExtraCard({
    super.key,
    required this.index,
    required this.view,
    required this.draft,
    required this.editable,
    required this.problem,
    required this.onName,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final RsvpView view;
  final RsvpDraft draft;
  final bool editable;
  final bool Function(String key) problem;
  final ValueChanged<String> onName;
  final void Function(String fieldId, Object? value) onChanged;
  final VoidCallback onRemove;

  @override
  State<_ExtraCard> createState() => _ExtraCardState();
}

class _ExtraCardState extends State<_ExtraCard> {
  late final TextEditingController _name = TextEditingController(
    text: widget.draft.extras[widget.index].name,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.rsvp;
    final cp = context.cp;
    final i = widget.index;
    final extra = widget.draft.extras[i];
    final host = widget.view.guest(extra.guestOf)?.name ?? '';
    return CpCard(
      padding: EdgeInsets.all(cp.space.lg),
      key: Key('$_k.extra.$i'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: cp.space.md,
        children: [
          Text(strings.guestOf(host), style: cp.type.titleSmall),
          CpTextField(
            label: strings.extraName,
            fieldKey: Key('$_k.extra.$i.name'),
            controller: _name,
            help: strings.extraNameHelp,
            enabled: widget.editable,
            textInputAction: TextInputAction.next,
            onChanged: widget.onName,
          ),
          for (final q in widget.draft.questionsFor(
            widget.view,
            extra.guestOf,
            extraIndex: i,
          ))
            AnswerInput(
              language: context.languageCode,
              key: Key('$_k.extra.$i.${q.id}'),
              field: q,
              value: extra.answers[q.id],
              keyPrefix: '$_k.extra.$i',
              showError: widget.problem('extras.$i.${q.id}'),
              onChanged: widget.editable
                  ? (v) => widget.onChanged(q.id, v)
                  : (_) {},
            ),
          if (widget.editable)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: CpButton.text(
                key: Key('$_k.extra.$i.remove'),
                label: strings.removeExtra,
                icon: CpIcons.actionDelete,
                onPressed: widget.onRemove,
              ),
            ),
        ],
      ),
    );
  }
}
