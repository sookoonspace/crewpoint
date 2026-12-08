import 'package:intl/intl.dart';

/// [cents] in [currency] as people read prices: "$150" when whole,
/// "$12.50" otherwise (Spec #321 Req 12, 13). Formatted the same way in
/// every language, so amounts read identically in English and Gujarati
/// (Req 40).
String formatMoney(int cents, String currency) => NumberFormat.simpleCurrency(
  name: currency,
  locale: 'en_US',
  decimalDigits: cents % 100 == 0 ? 0 : 2,
).format(cents / 100);
