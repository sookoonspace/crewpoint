import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:crewpoint_app/app/core/design/components/components.dart';
import 'package:crewpoint_app/app/core/design/tokens/cp_icons.dart';
import 'package:crewpoint_app/app/core/design/tokens/tokens.dart';
import 'package:crewpoint_app/app/core/i18n/app_strings.dart';
import 'package:crewpoint_app/app/core/providers.dart';
import 'package:crewpoint_app/app/features/dashboard/domain/models/event.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category.dart';
import 'package:crewpoint_app/app/features/participants/domain/models/category_preview.dart';

const _k = 'fields.ageMoves';

/// How saving age groups ended.
enum AgeGroupSave { saved, cancelled, failed }

/// Saves [next] as the event's age groups (#351). The server first says
/// who already in the event would move; when anyone would, the organizer
/// chooses (in [AgeGroupMovesSheet]) to keep them or move them, and, when
/// moving in a priced event, whether fees stay or follow. Nobody moving
/// saves at once.
Future<AgeGroupSave> saveAgeGroups(
  BuildContext context,
  WidgetRef ref,
  EventModel event,
  List<EventCategory> next,
) async {
  final calls = ref.read(memberCallsProvider);
  final s = context.strings.ageGroupMoves;
  final messenger = ScaffoldMessenger.of(context);
  final before = categoriesOf(event.settings);
  try {
    final preview = await calls.previewCategories(
      eventId: event.id,
      categories: next,
    );
    var existing = ExistingPeople.keep;
    var fees = MovedFees.keep;
    if (preview.total > 0) {
      if (!context.mounted) return AgeGroupSave.cancelled;
      final choice = await showCpSheet<(ExistingPeople, MovedFees)>(
        context: context,
        title: s.title,
        builder: (_) => AgeGroupMovesSheet(
          event: event,
          preview: preview,
          names: {
            for (final c in [...before, ...next]) c.id: c.name,
          },
        ),
      );
      if (choice == null) return AgeGroupSave.cancelled;
      (existing, fees) = choice;
    }
    final moved = await calls.saveCategories(
      eventId: event.id,
      categories: next,
      existing: existing,
      fees: fees,
    );
    messenger.showSnackBar(SnackBar(content: Text(s.saved(moved))));
    return AgeGroupSave.saved;
  } on Object catch (e, st) {
    log('saveCategories failed', error: e, stackTrace: st);
    return AgeGroupSave.failed;
  }
}

/// "N people already registered would move to a different age group",
/// the moves, then Keep them where they are or Move them; when moving in
/// a priced event, Keep what each group owes or Update their fees (only
/// with money.refund). Pops the choice, or null on Cancel.
class AgeGroupMovesSheet extends StatefulWidget {
  const AgeGroupMovesSheet({
    super.key,
    required this.event,
    required this.preview,
    required this.names,
  });

  final EventModel event;
  final CategoryPreview preview;

  /// Age group names by ID, old and new.
  final Map<String, String> names;

  @override
  State<AgeGroupMovesSheet> createState() => _AgeGroupMovesSheetState();
}

class _AgeGroupMovesSheetState extends State<AgeGroupMovesSheet> {
  var _existing = ExistingPeople.keep;
  var _fees = MovedFees.keep;

  @override
  Widget build(BuildContext context) {
    final s = context.strings.ageGroupMoves;
    final cp = context.cp;
    final p = widget.preview;
    final words = widget.event.wordsIn(context.languageCode);
    final category = words.one('category').toLowerCase();
    final group = words.one('group').toLowerCase();
    final groups = words.other('group').toLowerCase();
    String name(String? id) =>
        id == null ? s.noGroup : widget.names[id] ?? s.noGroup;
    final text = cp.type.bodyMedium.copyWith(color: cp.colors.text);
    final muted = cp.type.bodyMedium.copyWith(color: cp.colors.textMuted);
    Widget choice<T>({
      required Key key,
      required T value,
      required T selected,
      required String title,
      required String help,
      required ValueChanged<T> onChanged,
    }) => CpListRow(
      key: key,
      title: title,
      subtitle: help,
      selected: value == selected,
      trailing: value == selected
          ? Icon(
              CpIcons.check,
              size: cp.sizes.iconMd,
              color: cp.colors.accent,
              semanticLabel: title,
            )
          : null,
      onTap: () => setState(() => onChanged(value)),
    );
    final moving = _existing == ExistingPeople.move;

    return Column(
      key: const Key('$_k.sheet'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: cp.space.md,
      children: [
        Text(s.body(p.total, category), style: text),
        for (final (i, m) in p.moves.indexed)
          Text(
            s.line(m.count, name(m.from), name(m.to)),
            key: Key('$_k.line.$i'),
            style: text,
          ),
        if (p.noBirthDate > 0)
          Text(
            s.noBirthDate(p.noBirthDate),
            key: const Key('$_k.noBirthDate'),
            style: muted,
          ),
        CpCard(
          child: CpRowGroup(
            children: [
              choice(
                key: const Key('$_k.keep'),
                value: ExistingPeople.keep,
                selected: _existing,
                title: s.keep,
                help: s.keepHelp,
                onChanged: (v) => _existing = v,
              ),
              choice(
                key: const Key('$_k.move'),
                value: ExistingPeople.move,
                selected: _existing,
                title: s.move(category),
                help: s.moveHelp,
                onChanged: (v) => _existing = v,
              ),
            ],
          ),
        ),
        if (moving && p.priced) ...[
          CpSectionHeader(title: s.feesHeading),
          if (p.canUpdateFees)
            CpCard(
              child: CpRowGroup(
                children: [
                  choice(
                    key: const Key('$_k.feesKeep'),
                    value: MovedFees.keep,
                    selected: _fees,
                    title: s.feesKeep(group),
                    help: s.feesKeepHelp(groups),
                    onChanged: (v) => _fees = v,
                  ),
                  choice(
                    key: const Key('$_k.feesUpdate'),
                    value: MovedFees.update,
                    selected: _fees,
                    title: s.feesUpdate,
                    help: s.feesUpdateHelp,
                    onChanged: (v) => _fees = v,
                  ),
                ],
              ),
            )
          else
            Text(
              s.feesOnlyFinance(group),
              key: const Key('$_k.feesOnlyFinance'),
              style: muted,
            ),
        ],
        CpButton(
          key: const Key('$_k.save'),
          label: s.save,
          expand: true,
          onPressed: () => Navigator.of(context).pop((
            _existing,
            moving && p.priced && p.canUpdateFees ? _fees : MovedFees.keep,
          )),
        ),
        CpButton.text(
          key: const Key('$_k.cancel'),
          label: s.cancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
