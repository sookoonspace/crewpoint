import 'package:flutter/foundation.dart';

/// What changing an event's age groups would do to people already in it
/// (#351), from `saveCategories` with `preview: true`.
@immutable
class CategoryPreview {
  const CategoryPreview({
    this.total = 0,
    this.moves = const [],
    this.noBirthDate = 0,
    this.priced = false,
    this.canUpdateFees = false,
  });

  factory CategoryPreview.fromMap(Map<String, Object?> data) => CategoryPreview(
    total: (data['total'] as num?)?.toInt() ?? 0,
    moves: [
      for (final m in (data['moves'] as List?) ?? const [])
        if (m is Map)
          (
            from: m['from'] as String?,
            to: m['to'] as String?,
            count: (m['count'] as num?)?.toInt() ?? 0,
          ),
    ],
    noBirthDate: (data['noBirthDate'] as num?)?.toInt() ?? 0,
    priced: data['priced'] == true,
    canUpdateFees: data['canUpdateFees'] == true,
  );

  /// How many people would move.
  final int total;

  /// Moves by old and new age group ID (null: none), largest first.
  final List<({String? from, String? to, int count})> moves;

  /// People who stay because their birth date is not known.
  final int noBirthDate;

  /// Whether the event has prices, so fees could change.
  final bool priced;

  /// Whether the caller may let fees follow (money.refund).
  final bool canUpdateFees;
}

/// What happens to people already in the event when age groups change.
enum ExistingPeople { keep, move }

/// When moving people, whether what each group owes stays or follows.
enum MovedFees { keep, update }
