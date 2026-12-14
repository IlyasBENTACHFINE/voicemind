import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/security/log_redactor.dart';
import '../../../core/services/settings_controller.dart';

/// Remote side of sync, abstracted for tests.
abstract class SyncRemote {
  Future<void> upsert(String table, List<Map<String, dynamic>> rows);
  Future<List<Map<String, dynamic>>> changesSince(
    String table,
    String? cursor,
    int limit,
  );
}

class SupabaseSyncRemote implements SyncRemote {
  SupabaseSyncRemote(this._c);
  final sb.SupabaseClient _c;

  @override
  Future<void> upsert(String table, List<Map<String, dynamic>> rows) =>
      _c.from(table).upsert(rows, onConflict: 'id');

  @override
  Future<List<Map<String, dynamic>>> changesSince(
    String table,
    String? cursor,
    int limit,
  ) async {
    var q = _c.from(table).select();
    if (cursor != null) q = q.gt('updated_at', cursor);
    final res = await q.order('updated_at', ascending: true).limit(limit);
    return List<Map<String, dynamic>>.from(res);
  }
}

/// Serializes DateTimes as UTC ISO-8601 (server `timestamptz`) and parses
/// them back to local time.
class UtcIsoSerializer extends ValueSerializer {
  const UtcIsoSerializer();
  static const _defaults = ValueSerializer.defaults();

  @override
  T fromJson<T>(dynamic json) {
    if (json is String && <T>[] is List<DateTime?>) {
      return DateTime.parse(json).toLocal() as T;
    }
    return _defaults.fromJson<T>(json);
  }

  @override
  dynamic toJson<T>(T value) => value is DateTime
      ? value.toUtc().toIso8601String()
      : _defaults.toJson<T>(value);
}

class _Spec<D extends DataClass> {
  const _Spec(this.name, this.table, this.fromJson);
  final String name;
  final TableInfo<Table, D> table;
  final D Function(Map<String, dynamic>, {ValueSerializer? serializer})
  fromJson;

  Future<void> upsertLocal(
    AppDatabase db,
    Map<String, dynamic> json,
    ValueSerializer ser,
  ) => db
      .into(table)
      .insertOnConflictUpdate(fromJson(json, serializer: ser) as Insertable<D>);
}

class SyncReport {
  const SyncReport(this.pushed, this.pulled);
  final int pushed;
  final int pulled;
}

final syncServiceProvider = Provider<SyncService?>((ref) {
  final config = ref.watch(appConfigProvider);
  if (!config.hasBackend) return null;
  return SyncService(
    ref.watch(databaseProvider),
    SupabaseSyncRemote(sb.Supabase.instance.client),
    ref.watch(sharedPreferencesProvider),
  );
});

/// Offline-first synchronization.
///
/// * Push: rows flagged `dirty` are upserted. The server keeps the newest
///   version by `client_updated_at` (trigger `lww_guard`), so a stale device
///   can never overwrite newer data.
/// * Pull: rows with server `updated_at` > per-table cursor are merged; a
///   local dirty row wins only if it is newer than the remote copy.
/// * Deletes are soft (`deleted_at`) so they propagate like updates.
/// * Guest → account migration: guest rows are all `dirty`, so the first sync
///   after sign-in uploads them; the server stamps `user_id = auth.uid()`.
class SyncService {
  SyncService(this._db, this._remote, this._prefs);

  final AppDatabase _db;
  final SyncRemote _remote;
  final SharedPreferences _prefs;

  static const _serializer = UtcIsoSerializer();
  static const _batch = 200;

  // Parents before children (foreign keys).
  late final List<_Spec> _specs = [
    _Spec<TaskRow>('tasks', _db.tasks, TaskRow.fromJson),
    _Spec<SubtaskRow>('subtasks', _db.subtasks, SubtaskRow.fromJson),
    _Spec<NoteRow>('notes', _db.notes, NoteRow.fromJson),
    _Spec<EventRow>('events', _db.events, EventRow.fromJson),
    _Spec<ReminderRow>('reminders', _db.reminders, ReminderRow.fromJson),
    _Spec<ShoppingListRow>(
      'shopping_lists',
      _db.shoppingLists,
      ShoppingListRow.fromJson,
    ),
    _Spec<ShoppingItemRow>(
      'shopping_items',
      _db.shoppingItems,
      ShoppingItemRow.fromJson,
    ),
  ];

  bool _running = false;

  Future<SyncReport> sync() async {
    if (_running) return const SyncReport(0, 0);
    _running = true;
    try {
      var pushed = 0, pulled = 0;
      for (final s in _specs) {
        pushed += await _push(s);
      }
      for (final s in _specs) {
        pulled += await _pull(s);
      }
      return SyncReport(pushed, pulled);
    } finally {
      _running = false;
    }
  }

  Future<int> _push(_Spec s) async {
    final t = s.table;
    final dirtyCol = t.columnsByName['dirty']! as GeneratedColumn<bool>;
    final rows = await (_db.select(
      t,
    )..where((_) => dirtyCol.equals(true))).get();
    if (rows.isEmpty) return 0;
    for (var i = 0; i < rows.length; i += _batch) {
      final chunk = rows.skip(i).take(_batch).toList();
      await _remote.upsert(
        s.name,
        chunk.map((r) => toRemote(r.toJson(serializer: _serializer))).toList(),
      );
      for (final r in chunk) {
        final json = r.toJson(serializer: _serializer);
        // Clear the flag only if the row didn't change during upload.
        await _db.customUpdate(
          'UPDATE ${t.actualTableName} SET dirty = 0 WHERE id = ? AND updated_at = ?',
          variables: [
            Variable.withString(json['id'] as String),
            Variable.withDateTime(DateTime.parse(json['updatedAt'] as String)),
          ],
          updates: {t},
        );
      }
    }
    return rows.length;
  }

  Future<int> _pull(_Spec s) async {
    final key = 'sync_cursor_${s.name}';
    var cursor = _prefs.getString(key);
    var total = 0;
    while (true) {
      final remote = await _remote.changesSince(s.name, cursor, 500);
      if (remote.isEmpty) break;
      await _db.transaction(() async {
        for (final r in remote) {
          final local = fromRemote(r);
          final id = local['id'] as String;
          final idCol = s.table.columnsByName['id']! as GeneratedColumn<String>;
          final existing = await (_db.select(
            s.table,
          )..where((_) => idCol.equals(id))).getSingleOrNull();
          if (existing != null) {
            final ej = existing.toJson(serializer: _serializer);
            final localNewer =
                ej['dirty'] == true &&
                DateTime.parse(ej['updatedAt'] as String)
                    .isAfter(DateTime.parse(local['updatedAt'] as String));
            if (localNewer) continue;
          }
          await s.upsertLocal(_db, local, _serializer);
          total++;
        }
      });
      cursor = remote.last['updated_at'] as String;
      await _prefs.setString(key, cursor);
      if (remote.length < 500) break;
    }
    return total;
  }

  /// Resets cursors (e.g. after sign-out or account switch).
  Future<void> resetCursors() async {
    for (final s in _specs) {
      await _prefs.remove('sync_cursor_${s.name}');
    }
  }

  // ---- mapping -------------------------------------------------------------

  static String _snake(String s) =>
      s.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
  static String _camel(String s) =>
      s.replaceAllMapped(RegExp(r'_([a-z])'), (m) => m[1]!.toUpperCase());

  /// Local JSON → server row. `updatedAt` becomes `client_updated_at`; the
  /// server owns `updated_at` and `user_id`.
  static Map<String, dynamic> toRemote(Map<String, dynamic> json) {
    final out = <String, dynamic>{};
    json.forEach((k, v) {
      if (k == 'dirty') return;
      if (k == 'updatedAt') {
        out['client_updated_at'] = v;
        return;
      }
      out[_snake(k)] = v;
    });
    return out;
  }

  static Map<String, dynamic> fromRemote(Map<String, dynamic> row) {
    final out = <String, dynamic>{};
    row.forEach((k, v) {
      if (k == 'user_id' || k == 'updated_at') return;
      if (k == 'client_updated_at') {
        out['updatedAt'] = v;
        return;
      }
      out[_camel(k)] = v;
    });
    out['dirty'] = false;
    return out;
  }
}

enum SyncStatus { idle, running, done, failed }

final syncControllerProvider = NotifierProvider<SyncController, SyncStatus>(
  SyncController.new,
);

/// Runs sync and records the time; errors are logged and reflected in
/// state, never thrown at the UI.
class SyncController extends Notifier<SyncStatus> {
  @override
  SyncStatus build() => SyncStatus.idle;

  Future<SyncReport?> sync() async {
    final svc = ref.read(syncServiceProvider);
    if (svc == null || state == SyncStatus.running) return null;
    state = SyncStatus.running;
    try {
      final report = await svc.sync();
      await ref
          .read(settingsProvider.notifier)
          .setLastSync(ref.read(clockProvider)());
      state = SyncStatus.done;
      return report;
    } catch (e) {
      LogRedactor.log('sync failed: $e');
      state = SyncStatus.failed;
      return null;
    }
  }
}
