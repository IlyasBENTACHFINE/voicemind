import 'extraction_models.dart';

/// Defensive client-side validation of extraction results. The server
/// validates first (supabase/functions/_shared/validate.ts); this guards
/// against corrupted local data, old app versions and the local parser.
abstract final class ExtractionValidator {
  static const maxItems = 50;
  static const maxTitle = 200;
  static const maxDescription = 2000;
  static const maxListItems = 100;

  static final _date = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final _time = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

  static ExtractionResult sanitize(ExtractionResult r, {String? timezone}) {
    final items = <ExtractedItem>[];
    for (final i in r.items.take(maxItems)) {
      final title = _clip(i.title.trim(), maxTitle);
      if (title.isEmpty) continue;
      final date = i.date != null && isRealDate(i.date!) ? i.date : null;
      final time = i.time != null && _time.hasMatch(i.time!) ? i.time : null;
      final endTime = i.endTime != null && _time.hasMatch(i.endTime!)
          ? i.endTime
          : null;
      items.add(
        i.copyWith(
          title: title,
          description: i.description == null
              ? null
              : _clip(i.description!.trim(), maxDescription),
          date: date,
          time: time,
          endTime: endTime,
          timezone: i.timezone ?? timezone,
          category: kCategories.contains(i.category) ? i.category : null,
          recurrence: kRecurrences.contains(i.recurrence) ? i.recurrence : null,
          listItems: i.listItems
              .map((e) => _clip(e.trim(), 120))
              .where((e) => e.isNotEmpty)
              .take(maxListItems)
              .toList(),
          people: i.people
              .map((e) => _clip(e.trim(), 80))
              .where((e) => e.isNotEmpty)
              .take(10)
              .toList(),
          // Missing date for an event/reminder → ask the user rather than guess.
          requiresClarification:
              i.requiresClarification ||
              ((i.type == ItemType.event || i.type == ItemType.reminder) &&
                  date == null &&
                  time == null),
        ),
      );
    }
    return r.copyWith(items: items);
  }

  /// `yyyy-MM-dd` that exists on the calendar. `DateTime.tryParse` alone
  /// would silently roll "2026-02-30" over to March.
  static bool isRealDate(String s) {
    if (!_date.hasMatch(s)) return false;
    final d = DateTime.tryParse(s);
    if (d == null) return false;
    final p = s.split('-').map(int.parse).toList();
    return d.year == p[0] && d.month == p[1] && d.day == p[2];
  }

  static String _clip(String s, int max) =>
      s.length <= max ? s : s.substring(0, max);
}
