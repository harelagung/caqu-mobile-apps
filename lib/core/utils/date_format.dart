import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

bool _dateFormattingReady = false;

/// `intl` needs its locale tables loaded before the first `DateFormat` with a named locale.
/// Must be awaited before the first date is rendered. Idempotent.
Future<void> ensureDateFormatting() async {
  if (_dateFormattingReady) return;
  await initializeDateFormatting('id_ID');
  _dateFormattingReady = true;
}

/// Local calendar day as `yyyy-MM-dd`.
///
/// Pure by design: no clock read, so a list built for "today" can be built for any day and the
/// result is the same every time it is called. Reads `DateTime.now()` and the grouping silently
/// becomes untestable.
String groupKeyForDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// Heading for a group. Today and yesterday are named rather than dated, because a list of
/// transactions is read far more often by "what did I just spend" than by calendar date.
String groupLabelForKey(String key, DateTime now) {
  if (key == groupKeyForDate(now)) return 'Hari ini';
  if (key == groupKeyForDate(now.subtract(const Duration(days: 1)))) return 'Kemarin';
  return formatTanggalPanjang(_parseKey(key));
}

String formatTanggalPendek(DateTime date) =>
    DateFormat('d MMM yyyy', 'id_ID').format(date);

String formatBulanTahun(DateTime date) => DateFormat('MMMM yyyy', 'id_ID').format(date);

String formatTanggalPanjang(DateTime date) =>
    DateFormat('d MMMM yyyy', 'id_ID').format(date);

String formatWaktu(DateTime date) => DateFormat('HH:mm', 'id_ID').format(date);

/// Start of the containing month, inclusive.
DateTime monthStart(DateTime any) => DateTime(any.year, any.month);

/// Start of the month after the containing one, exclusive. Periods are half-open
/// `[start, end)` so a month boundary needs no special case for its last day.
DateTime monthEndExclusive(DateTime any) => DateTime(any.year, any.month + 1);

DateTime dayStart(DateTime any) => DateTime(any.year, any.month, any.day);

DateTime dayEndExclusive(DateTime any) => DateTime(any.year, any.month, any.day + 1);

DateTime _parseKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) {
    throw FormatException('group key must be yyyy-MM-dd', key);
  }
  return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}
