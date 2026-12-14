import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/security/log_redactor.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/dates.dart';

final reminderRepositoryProvider = Provider<ReminderRepository>(
  (ref) => ReminderRepository(
    ref.watch(databaseProvider),
    ref.watch(notificationServiceProvider),
    ref.watch(clockProvider),
    () => ref.read(timezoneNameProvider),
  ),
);

/// Reminders are persisted locally and scheduled with the OS notification
/// scheduler, so they fire offline. Date-only reminders fire at 09:00.
class ReminderRepository {
  ReminderRepository(this._db, this._notifications, this._clock, this._zone);

  final AppDatabase _db;
  final NotificationService _notifications;
  final DateTime Function() _clock;
  final String Function() _zone;
  final _rand = Random.secure();

  static const defaultHour = 9;

  Stream<List<ReminderRow>> watch({bool includeCompleted = false}) {
    final sel = _db.select(_db.reminders)..where((r) => r.deletedAt.isNull());
    if (!includeCompleted) sel.where((r) => r.completed.equals(false));
    sel.orderBy([
      (r) => OrderingTerm.asc(r.completed),
      (r) => OrderingTerm(expression: r.remindAt, nulls: NullsOrder.last),
    ]);
    return sel.watch();
  }

  Future<String> create({
    required String title,
    DateTime? remindAt,
    bool hasTime = true,
    String? recurrence,
    String? sourceCaptureId,
  }) async {
    final id = newId();
    final now = _clock();
    final at = remindAt == null || hasTime
        ? remindAt
        : DateTime(remindAt.year, remindAt.month, remindAt.day, defaultHour);
    final notificationId = _rand.nextInt(1 << 30);
    await _db
        .into(_db.reminders)
        .insert(
          RemindersCompanion.insert(
            id: Value(id),
            title: title.trim(),
            remindAt: Value(at),
            hasTime: Value(hasTime),
            recurrence: Value(recurrence),
            notificationId: notificationId,
            sourceCaptureId: Value(sourceCaptureId),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    await _schedule(notificationId, title, at, recurrence);
    return id;
  }

  Future<void> update(
    ReminderRow r, {
    required String title,
    DateTime? remindAt,
    required bool hasTime,
    String? recurrence,
  }) async {
    await (_db.update(_db.reminders)..where((x) => x.id.equals(r.id))).write(
      RemindersCompanion(
        title: Value(title.trim()),
        remindAt: Value(remindAt),
        hasTime: Value(hasTime),
        recurrence: Value(recurrence),
        updatedAt: Value(_clock()),
        dirty: const Value(true),
      ),
    );
    await _notifications.cancel(r.notificationId);
    await _schedule(r.notificationId, title, remindAt, recurrence);
  }

  Future<void> snooze(ReminderRow r, Duration by) async {
    final at = _clock().add(by);
    await _setTime(r, at);
  }

  Future<void> snoozeUntil(ReminderRow r, DateTime at) => _setTime(r, at);

  Future<void> _setTime(ReminderRow r, DateTime at) async {
    await (_db.update(_db.reminders)..where((x) => x.id.equals(r.id))).write(
      RemindersCompanion(
        remindAt: Value(at),
        hasTime: const Value(true),
        completed: const Value(false),
        updatedAt: Value(_clock()),
        dirty: const Value(true),
      ),
    );
    await _notifications.cancel(r.notificationId);
    await _schedule(r.notificationId, r.title, at, r.recurrence);
  }

  Future<void> setCompleted(ReminderRow r, bool done) async {
    await (_db.update(_db.reminders)..where((x) => x.id.equals(r.id))).write(
      RemindersCompanion(
        completed: Value(done),
        updatedAt: Value(_clock()),
        dirty: const Value(true),
      ),
    );
    if (done) {
      await _notifications.cancel(r.notificationId);
    } else {
      await _schedule(r.notificationId, r.title, r.remindAt, r.recurrence);
    }
  }

  Future<void> softDelete(ReminderRow r) async {
    await (_db.update(_db.reminders)..where((x) => x.id.equals(r.id))).write(
      RemindersCompanion(
        deletedAt: Value(_clock()),
        updatedAt: Value(_clock()),
        dirty: const Value(true),
      ),
    );
    await _notifications.cancel(r.notificationId);
  }

  /// Re-registers all pending notifications (after app start, timezone
  /// change, restore from sync or permission grant).
  Future<int> rescheduleAll() async {
    await _notifications.cancelAll();
    final rows = await (_db.select(
      _db.reminders,
    )..where((r) => r.deletedAt.isNull() & r.completed.equals(false))).get();
    var n = 0;
    for (final r in rows) {
      if (await _schedule(
        r.notificationId,
        r.title,
        r.remindAt,
        r.recurrence,
      )) {
        n++;
      }
    }
    return n;
  }

  Future<bool> _schedule(
    int id,
    String title,
    DateTime? at,
    String? recurrence,
  ) async {
    if (at == null) return false;
    final now = _clock();
    var when = at;
    if (recurrence != null) {
      while (!when.isAfter(now)) {
        when = Dates.nextOccurrence(when, recurrence);
      }
    } else if (!when.isAfter(now)) {
      return false; // past one-off reminders are shown as overdue, not fired
    }
    try {
      final loc = tz.getLocation(_zone());
      await _notifications.schedule(
        id: id,
        title: title,
        at: tz.TZDateTime.from(when, loc),
        recurrence: recurrence,
      );
      return true;
    } catch (e) {
      LogRedactor.log('reminder schedule failed: $e');
      return false;
    }
  }
}
