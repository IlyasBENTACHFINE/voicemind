import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/utils/dates.dart';

class Stats {
  const Stats({
    required this.completedTotal,
    required this.openTotal,
    required this.capturesTotal,
    required this.completedPerDay,
    required this.capturesPerDay,
    required this.completedThisWeek,
  });

  final int completedTotal;
  final int openTotal;
  final int capturesTotal;
  final int completedThisWeek;

  /// Last 7 days, oldest first.
  final List<int> completedPerDay;
  final List<int> capturesPerDay;

  double get completionRate {
    final all = completedTotal + openTotal;
    return all == 0 ? 0 : completedTotal / all;
  }
}

final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) =>
      StatsRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

final statsProvider = StreamProvider<Stats>(
  (ref) => ref.watch(statsRepositoryProvider).watch(),
);

class StatsRepository {
  StatsRepository(this._db, this._clock);
  final AppDatabase _db;
  final DateTime Function() _clock;

  Stream<Stats> watch() =>
      _db.select(_db.tasks).watch().asyncMap((_) => compute());

  Future<Stats> compute() async {
    final now = _clock();
    final tasks = await (_db.select(
      _db.tasks,
    )..where((t) => t.deletedAt.isNull())).get();
    final captures = await (_db.select(
      _db.captures,
    )..where((c) => c.deletedAt.isNull())).get();
    final start = Dates.startOfDay(now).subtract(const Duration(days: 6));
    final completedPerDay = List<int>.filled(7, 0);
    final capturesPerDay = List<int>.filled(7, 0);
    for (final t in tasks) {
      final c = t.completedAt;
      if (t.completed && c != null && !c.isBefore(start)) {
        final idx = Dates.startOfDay(c).difference(start).inDays;
        if (idx >= 0 && idx < 7) completedPerDay[idx]++;
      }
    }
    for (final c in captures) {
      if (!c.recordedAt.isBefore(start)) {
        final idx = Dates.startOfDay(c.recordedAt).difference(start).inDays;
        if (idx >= 0 && idx < 7) capturesPerDay[idx]++;
      }
    }
    final weekStart = Dates.startOfWeek(now);
    return Stats(
      completedTotal: tasks.where((t) => t.completed).length,
      openTotal: tasks.where((t) => !t.completed).length,
      capturesTotal: captures.length,
      completedPerDay: completedPerDay,
      capturesPerDay: capturesPerDay,
      completedThisWeek: tasks
          .where(
            (t) =>
                t.completed &&
                t.completedAt != null &&
                !t.completedAt!.isBefore(weekStart),
          )
          .length,
    );
  }
}
