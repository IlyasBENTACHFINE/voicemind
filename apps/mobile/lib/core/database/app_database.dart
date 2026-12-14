import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

export 'tables.dart' show newId;

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Tasks,
    Subtasks,
    Notes,
    Events,
    Reminders,
    ShoppingLists,
    ShoppingItems,
    Captures,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'voicemind'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_tasks_due ON tasks (due_at)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_events_start ON events (start_at)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_captures_status ON captures (status)',
      );
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Permanently wipes all local data (used by "delete local data" and
  /// after account deletion).
  Future<void> wipe() => transaction(() async {
    for (final table in allTables.toList().reversed) {
      await delete(table).go();
    }
  });
}
