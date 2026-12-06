import 'package:crewpoint_app/app/core/utils/csv_safety.dart';
import 'package:crewpoint_app/app/features/registration/domain/rsvp.dart';

/// The column headings and status words of the personal links CSV, in the
/// viewer's language and the event's words.
typedef RsvpLinkCsvLabels = ({
  String group,
  String contact,
  String email,
  String phone,
  String link,
  String status,
  String Function(RsvpDelivery) delivery,
});

/// Personal links as CSV (Spec #233 Req 13b; #253), for mail merges or
/// printed cards: one row per group with its name, contact, email and
/// phone (blank for a viewer who may not read them), link and delivery
/// state. Every cell goes through [neutraliseCsvCell]. Pure.
String rsvpLinksCsv(List<RsvpLinkRow> rows, RsvpLinkCsvLabels labels) {
  String cell(String raw) {
    final value = neutraliseCsvCell(raw);
    return RegExp(r'[",\r\n]').hasMatch(value)
        ? '"${value.replaceAll('"', '""')}"'
        : value;
  }

  final lines = [
    [
      labels.group,
      labels.contact,
      labels.email,
      labels.phone,
      labels.link,
      labels.status,
    ],
    for (final r in rows)
      [
        r.groupName,
        r.contactName,
        r.email ?? '',
        r.phone ?? '',
        r.link,
        labels.delivery(r.delivery),
      ],
  ];
  return '${lines.map((l) => l.map(cell).join(',')).join('\r\n')}\r\n';
}
