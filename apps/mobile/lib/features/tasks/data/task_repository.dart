import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/utils/dates.dart';
import '../domain/task_query.dart';

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) =>
      TaskRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

class TaskRepository {
  TaskRepository(this._db, this._clock);

  final AppDatabase _db;
  final DateTime Function() _clock;

  $TasksTable get _t => _db.tasks;

  Stream<List<TaskRow>> watch(TaskQuery q) {
    final now = _clock();
    final sel = _db.select(_t)..where((t) => t.deletedAt.isNull());
    switch (q.filter) {
      case TaskFilter.open:
        sel.where((t) => t.completed.equals(false));
      case TaskFilter.completed:
        sel.where((t) => t.completed.equals(true));
      case TaskFilter.today:
        sel.where(
          (t) =>
              t.completed.equals(false) &
              t.dueAt.isSmallerOrEqualValue(Dates.endOfDay(now)),
        );
      case TaskFilter.all:
        break;
    }
    if (q.query.trim().isNotEmpty) {
      final like = '%${q.query.trim()}%';
      sel.where((t) => t.title.like(like) | t.description.like(like));
    }
    if (q.category != null) sel.where((t) => t.category.equals(q.category!));
    sel.orderBy([
      (t) => OrderingTerm.asc(t.completed),
      switch (q.sort) {
        TaskSort.due => (t) => OrderingTerm(
          expression: t.dueAt,
          mode: OrderingMode.asc,
          nulls: NullsOrder.last,
        ),
        TaskSort.priority => (t) => OrderingTerm.desc(t.priority),
        TaskSort.created => (t) => OrderingTerm.desc(t.createdAt),
      },
      (t) => OrderingTerm.desc(t.createdAt),
    ]);
    return sel.watch();
  }

  Stream<List<TaskRow>> watchDueToday() {
    final now = _clock();
    return (_db.select(_t)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.dueAt.isBetweenValues(
                  Dates.startOfDay(now),
                  Dates.endOfDay(now),
                ),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.dueAt)]))
        .watch();
  }

  Stream<List<TaskRow>> watchOverdue() {
    final now = _clock();
    return (_db.select(_t)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.completed.equals(false) &
                t.dueAt.isSmallerThanValue(Dates.startOfDay(now)),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.dueAt)]))
        .watch();
  }

  Future<TaskRow?> byId(String id) =>
      (_db.select(_t)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<TaskRow?> watchById(String id) =>
      (_db.select(_t)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<String> create({
    required String title,
    String? description,
    DateTime? dueAt,
    bool hasDueTime = false,
    int priority = 0,
    String? category,
    String? recurrence,
    String? sourceCaptureId,
  }) async {
    final id = newId();
    final now = _clock();
    await _db
        .into(_t)
        .insert(
          TasksCompanion.insert(
            id: Value(id),
            title: title.trim(),
            description: Value(_blankToNull(description)),
            dueAt: Value(dueAt),
            hasDueTime: Value(hasDueTime),
            priority: Value(priority),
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
    String? title,
    Value<String?> description = const Value.absent(),
    Value<DateTime?> dueAt = const Value.absent(),
    bool? hasDueTime,
    int? priority,
    Value<String?> category = const Value.absent(),
    Value<String?> recurrence = const Value.absent(),
  }) => (_db.update(_t)..where((t) => t.id.equals(id))).write(
    TasksCompanion(
      title: title == null ? const Value.absent() : Value(title.trim()),
      description: description,
      dueAt: dueAt,
      hasDueTime: hasDueTime == null ? const Value.absent() : Value(hasDueTime),
      priority: priority == null ? const Value.absent() : Value(priority),
      category: category,
      recurrence: recurrence,
      updatedAt: Value(_clock()),
      dirty: const Value(true),
    ),
  );

  /// Completes a task. For recurring tasks the next occurrence is created
  /// (with its subtasks reset) so history is preserved.
  Future<String?> complete(String id) => _db.transaction(() async {
    final task = await byId(id);
    if (task == null) return null;
    final now = _clock();
    await (_db.update(_t)..where((t) => t.id.equals(id))).write(
      TasksCompanion(
        completed: const Value(true),
        completedAt: Value(now),
        updatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
    if (task.recurrence == null) return null;
    final base = task.dueAt ?? now;
    var next = Dates.nextOccurrence(base, task.recurrence!);
    while (next.isBefore(Dates.startOfDay(now))) {
      next = Dates.nextOccurrence(next, task.recurrence!);
    }
    final nextId = await create(
      title: task.title,
      description: task.description,
      dueAt: next,
      hasDueTime: task.hasDueTime,
      priority: task.priority,
      category: task.category,
      recurrence: task.recurrence,
    );
    final subs = await (_db.select(
      _db.subtasks,
    )..where((s) => s.taskId.equals(id) & s.deletedAt.isNull())).get();
    for (final s in subs) {
      await addSubtask(nextId, s.title, position: s.position);
    }
    return nextId;
  });

  Future<void> reopen(String id) =>
      (_db.update(_t)..where((t) => t.id.equals(id))).write(
        TasksCompanion(
          completed: const Value(false),
          completedAt: const Value(null),
          updatedAt: Value(_clock()),
          dirty: const Value(true),
        ),
      );

  Future<void> softDelete(String id) =>
      (_db.update(_t)..where((t) => t.id.equals(id))).write(
        TasksCompanion(
          deletedAt: Value(_clock()),
          updatedAt: Value(_clock()),
          dirty: const Value(true),
        ),
      );

  Future<void> restore(String id) =>
      (_db.update(_t)..where((t) => t.id.equals(id))).write(
        TasksCompanion(
          deletedAt: const Value(null),
          updatedAt: Value(_clock()),
          dirty: const Value(true),
        ),
      );

  // ---- subtasks ------------------------------------------------------------

  Stream<List<SubtaskRow>> watchSubtasks(String taskId) =>
      (_db.select(_db.subtasks)
            ..where((s) => s.taskId.equals(taskId) & s.deletedAt.isNull())
            ..orderBy([(s) => OrderingTerm.asc(s.position)]))
          .watch();

  Future<void> addSubtask(String taskId, String title, {int? position}) async {
    final count =
        position ??
        (await (_db.select(
          _db.subtasks,
        )..where((s) => s.taskId.equals(taskId))).get()).length;
    final now = _clock();
    await _db
        .into(_db.subtasks)
        .insert(
          SubtasksCompanion.insert(
            taskId: taskId,
            title: title.trim(),
            position: Value(count),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  Future<void> toggleSubtask(SubtaskRow s) =>
      (_db.update(_db.subtasks)..where((x) => x.id.equals(s.id))).write(
        SubtasksCompanion(
          completed: Value(!s.completed),
          updatedAt: Value(_clock()),
          dirty: const Value(true),
        ),
      );

  Future<void> deleteSubtask(String id) =>
      (_db.update(_db.subtasks)..where((x) => x.id.equals(id))).write(
        SubtasksCompanion(
          deletedAt: Value(_clock()),
          updatedAt: Value(_clock()),
          dirty: const Value(true),
        ),
      );

  static String? _blankToNull(String? s) =>
      s == null || s.trim().isEmpty ? null : s.trim();
}
