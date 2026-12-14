import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/utils/dates.dart';

final eventRepositoryProvider = Provider<EventRepository>(
  (ref) =>
      EventRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

class EventRepository {
  EventRepository(this._db, this._clock);

  final AppDatabase _db;
  final DateTime Function() _clock;

  /// Events overlapping [start, end). Recurring events are expanded.
  Stream<List<EventRow>> watchRange(DateTime start, DateTime end) =>
      (_db.select(_db.events)
            ..where((e) => e.deletedAt.isNull())
            ..orderBy([(e) => OrderingTerm.asc(e.startAt)]))
          .watch()
          .map((rows) => expand(rows, start, end));

  Stream<List<EventRow>> watchUpcoming({int limit = 5}) {
    final now = _clock();
    return watchRange(
      Dates.startOfDay(now),
      now.add(const Duration(days: 30)),
    ).map(
      (rows) => rows
          .where((e) => (e.endAt ?? e.startAt).isAfter(now) || e.allDay)
          .take(limit)
          .toList(),
    );
  }

  /// Expands recurring events into concrete occurrences inside the window.
  static List<EventRow> expand(
    List<EventRow> rows,
    DateTime start,
    DateTime end,
  ) {
    final out = <EventRow>[];
    for (final e in rows) {
      if (e.recurrence == null) {
        final eEnd = e.endAt ?? e.startAt;
        if (e.startAt.isBefore(end) && !eEnd.isBefore(start)) out.add(e);
        continue;
      }
      final dur = e.endAt?.difference(e.startAt);
      var occ = e.startAt;
      var guard = 0;
      while (occ.isBefore(end) && guard++ < 1000) {
        if (!occ.isBefore(start) ||
            (dur != null && occ.add(dur).isAfter(start))) {
          out.add(
            e.copyWith(
              startAt: occ,
              endAt: Value(dur == null ? null : occ.add(dur)),
            ),
          );
        }
        occ = Dates.nextOccurrence(occ, e.recurrence!);
      }
    }
    out.sort((a, b) => a.startAt.compareTo(b.startAt));
    return out;
  }

  Future<EventRow?> byId(String id) =>
      (_db.select(_db.events)..where((e) => e.id.equals(id))).getSingleOrNull();

  Future<String> create({
    required String title,
    required DateTime startAt,
    DateTime? endAt,
    bool allDay = false,
    String? description,
    String? location,
    String? category,
    String? recurrence,
    String? sourceCaptureId,
  }) async {
    final id = newId();
    final now = _clock();
    await _db
        .into(_db.events)
        .insert(
          EventsCompanion.insert(
            id: Value(id),
            title: title.trim(),
            startAt: startAt,
            endAt: Value(endAt),
            allDay: Value(allDay),
            description: Value(description),
            location: Value(location),
            category: Value(category),
            recurrence: Value(recurrence),
            sourceCaptureId: Value(sourceCaptureId),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    return id;
  }

  Future<void> update(
    String id, {
    required String title,
    required DateTime startAt,
    DateTime? endAt,
    required bool allDay,
    String? description,
    String? location,
    String? recurrence,
  }) => (_db.update(_db.events)..where((e) => e.id.equals(id))).write(
    EventsCompanion(
      title: Value(title.trim()),
      startAt: Value(startAt),
      endAt: Value(endAt),
      allDay: Value(allDay),
      description: Value(description),
      location: Value(location),
      recurrence: Value(recurrence),
      updatedAt: Value(_clock()),
      dirty: const Value(true),
    ),
  );

  Future<void> softDelete(String id) =>
      (_db.update(_db.events)..where((e) => e.id.equals(id))).write(
        EventsCompanion(
          deletedAt: Value(_clock()),
          updatedAt: Value(_clock()),
          dirty: const Value(true),
        ),
      );
}
