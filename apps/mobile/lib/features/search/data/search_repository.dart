import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';

enum SearchKind { task, note, event, reminder, shopping, capture }

class SearchHit {
  const SearchHit({
    required this.kind,
    required this.id,
    required this.title,
    this.subtitle,
    this.date,
  });

  final SearchKind kind;
  final String id;
  final String title;
  final String? subtitle;
  final DateTime? date;
}

final searchRepositoryProvider = Provider<SearchRepository>(
  (ref) => SearchRepository(ref.watch(databaseProvider)),
);

/// Local full-text-ish search across all record types (works offline).
/// Uses LIKE with escaped input; fast enough for personal-scale data.
class SearchRepository {
  SearchRepository(this._db);
  final AppDatabase _db;

  static String _escape(String q) =>
      q.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');

  Future<List<SearchHit>> search(String query, {int perKind = 20}) async {
    final q = query.trim();
    if (q.length < 2) return const [];
    final like = '%${_escape(q)}%';
    Expression<bool> l(GeneratedColumn<String> c) =>
        c.like(like, escapeChar: r'\');

    final tasks =
        await (_db.select(_db.tasks)
              ..where(
                (t) => t.deletedAt.isNull() & (l(t.title) | l(t.description)),
              )
              ..limit(perKind))
            .get();
    final notes =
        await (_db.select(_db.notes)
              ..where(
                (n) =>
                    n.deletedAt.isNull() & (l(n.title) | l(n.body) | l(n.tags)),
              )
              ..limit(perKind))
            .get();
    final events =
        await (_db.select(_db.events)
              ..where(
                (e) =>
                    e.deletedAt.isNull() &
                    (l(e.title) | l(e.description) | l(e.location)),
              )
              ..limit(perKind))
            .get();
    final reminders =
        await (_db.select(_db.reminders)
              ..where((r) => r.deletedAt.isNull() & l(r.title))
              ..limit(perKind))
            .get();
    final items =
        await (_db.select(_db.shoppingItems)
              ..where((i) => i.deletedAt.isNull() & l(i.name))
              ..limit(perKind))
            .get();
    final lists =
        await (_db.select(_db.shoppingLists)
              ..where((s) => s.deletedAt.isNull() & l(s.name))
              ..limit(perKind))
            .get();
    final captures =
        await (_db.select(_db.captures)
              ..where((c) => c.deletedAt.isNull() & l(c.transcript))
              ..limit(perKind))
            .get();

    final listNames = {
      for (final s in await _db.select(_db.shoppingLists).get()) s.id: s.name,
    };

    return [
      for (final t in tasks)
        SearchHit(
          kind: SearchKind.task,
          id: t.id,
          title: t.title,
          subtitle: t.description,
          date: t.dueAt,
        ),
      for (final e in events)
        SearchHit(
          kind: SearchKind.event,
          id: e.id,
          title: e.title,
          subtitle: e.location,
          date: e.startAt,
        ),
      for (final r in reminders)
        SearchHit(
          kind: SearchKind.reminder,
          id: r.id,
          title: r.title,
          date: r.remindAt,
        ),
      for (final n in notes)
        SearchHit(
          kind: SearchKind.note,
          id: n.id,
          title: n.title.isEmpty ? _firstLine(n.body) : n.title,
          subtitle: n.title.isEmpty ? null : _firstLine(n.body),
          date: n.updatedAt,
        ),
      for (final s in lists)
        SearchHit(kind: SearchKind.shopping, id: s.id, title: s.name),
      for (final i in items)
        SearchHit(
          kind: SearchKind.shopping,
          id: i.listId,
          title: i.name,
          subtitle: listNames[i.listId],
        ),
      for (final c in captures)
        SearchHit(
          kind: SearchKind.capture,
          id: c.id,
          title: _snippet(c.transcript ?? '', q),
          date: c.recordedAt,
        ),
    ];
  }

  static String _firstLine(String s) => s.split('\n').first.trim();

  static String _snippet(String text, String q) {
    final i = text.toLowerCase().indexOf(q.toLowerCase());
    if (i < 0 || text.length <= 80) return text;
    final start = (i - 30).clamp(0, text.length);
    final end = (i + q.length + 50).clamp(0, text.length);
    return '${start > 0 ? '…' : ''}${text.substring(start, end)}${end < text.length ? '…' : ''}';
  }
}
