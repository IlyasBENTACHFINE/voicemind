import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

abstract final class Dates {
  static DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime endOfDay(DateTime d) => DateTime(
    d.year,
    d.month,
    d.day + 1,
  ).subtract(const Duration(microseconds: 1));
  static DateTime startOfWeek(DateTime d) =>
      startOfDay(d).subtract(Duration(days: d.weekday - 1));
  static DateTime startOfMonth(DateTime d) => DateTime(d.year, d.month);

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Converts a local calendar date/time expressed in [zone] into an
  /// absolute instant (DST-correct).
  static DateTime? toInstant(String? date, String? time, String zone) {
    if (date == null) return null;
    final d = DateTime.tryParse(date);
    if (d == null) return null;
    var h = 0, m = 0;
    if (time != null) {
      final parts = time.split(':');
      if (parts.length == 2) {
        h = int.tryParse(parts[0]) ?? 0;
        m = int.tryParse(parts[1]) ?? 0;
      }
    }
    tz.Location loc;
    try {
      loc = tz.getLocation(zone);
    } catch (_) {
      loc = tz.UTC;
    }
    return tz.TZDateTime(loc, d.year, d.month, d.day, h, m).toUtc();
  }

  static String isoDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
  static String hhmm(DateTime d) => DateFormat('HH:mm').format(d);

  /// Next occurrence for simple recurrence rules.
  static DateTime nextOccurrence(DateTime from, String rule) => switch (rule) {
    'daily' => DateTime(
      from.year,
      from.month,
      from.day + 1,
      from.hour,
      from.minute,
    ),
    'weekly' => DateTime(
      from.year,
      from.month,
      from.day + 7,
      from.hour,
      from.minute,
    ),
    'monthly' => _addMonths(from, 1),
    'yearly' => _addMonths(from, 12),
    _ => from,
  };

  static DateTime _addMonths(DateTime d, int months) {
    final target = DateTime(d.year, d.month + months, 1);
    final lastDay = DateTime(target.year, target.month + 1, 0).day;
    return DateTime(
      target.year,
      target.month,
      d.day > lastDay ? lastDay : d.day,
      d.hour,
      d.minute,
    );
  }

  /// "Today", "Tomorrow", weekday or date, localized via [locale].
  static String relativeDay(
    DateTime d,
    DateTime now,
    String locale, {
    required String today,
    required String tomorrow,
    required String yesterday,
  }) {
    final diff = startOfDay(d).difference(startOfDay(now)).inDays;
    if (diff == 0) return today;
    if (diff == 1) return tomorrow;
    if (diff == -1) return yesterday;
    if (diff > 1 && diff < 7) return DateFormat.EEEE(locale).format(d);
    if (d.year == now.year) return DateFormat.MMMd(locale).format(d);
    return DateFormat.yMMMd(locale).format(d);
  }
}
