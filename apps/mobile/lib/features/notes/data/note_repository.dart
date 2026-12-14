import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';

enum NoteFilter { all, favorites, ideas, archived }

final noteRepositoryProvider = Provider<NoteRepository>(
  (ref) =>
      NoteRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

class NoteRepository {
  NoteRepository(this._db, this._clock);

  final AppDatabase _db;
  final DateTime Function() _clock;

  Stream<List<NoteRow>> watch({
    NoteFilter filter = NoteFilter.all,
    String query = '',
    String? tag,
  }) {
    final sel = _db.select(_db.notes)..where((n) => n.deletedAt.isNull());
    switch (filter) {
      case NoteFilter.all:
        sel.where((n) => n.archived.equals(false));
      case NoteFilter.favorites:
        sel.where((n) => n.favorite.equals(true) & n.archived.equals(false));
      case NoteFilter.ideas:
        sel.where((n) => n.isIdea.equals(true) & n.archived.equals(false));
      case NoteFilter.archived:
        sel.where((n) => n.archived.equals(true));
    }
    if (query.trim().isNotEmpty) {
      final like = '%${query.trim()}%';
      sel.where(
        (n) => n.title.like(like) | n.body.like(like) | n.tags.like(like),
      );
    }
    if (tag != null) sel.where((n) => n.tags.like('%$tag%'));
    sel.orderBy([
      (n) => OrderingTerm.desc(n.favorite),
      (n) => OrderingTerm.desc(n.updatedAt),
    ]);
    return sel.watch();
  }

  Stream<NoteRow?> watchById(String id) => (_db.select(
    _db.notes,
  )..where((n) => n.id.equals(id))).watchSingleOrNull();

  Future<String> create({
    String title = '',
    String body = '',
    String? category,
    List<String> tags = const [],
    bool isIdea = false,
    String? sourceCaptureId,
  }) async {
    final id = newId();
    final now = _clock();
    await _db
        .into(_db.notes)
        .insert(
          NotesCompanion.insert(
            id: Value(id),
            title: Value(title.trim()),
            body: Value(body),
            category: Value(category),
            tags: Value(normalizeTags(tags)),
            isIdea: Value(isIdea),
            sourceCaptureId: Value(sourceCaptureId),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    return id;
  }

  Future<void> save(
    String id, {
    required String title,
    required String body,
    required List<String> tags,
    String? category,
  }) => (_db.update(_db.notes)..where((n) => n.id.equals(id))).write(
    NotesCompanion(
      title: Value(title.trim()),
      body: Value(body),
      tags: Value(normalizeTags(tags)),
      category: Value(category),
      updatedAt: Value(_clock()),
      dirty: const Value(true),
    ),
  );

  Future<void> setFavorite(String id, bool v) =>
      _flag(id, NotesCompanion(favorite: Value(v)));
  Future<void> setArchived(String id, bool v) =>
      _flag(id, NotesCompanion(archived: Value(v)));

  Future<void> softDelete(String id) =>
      _flag(id, NotesCompanion(deletedAt: Value(_clock())));

  Future<void> restore(String id) =>
      _flag(id, const NotesCompanion(deletedAt: Value(null)));

  Future<void> _flag(String id, NotesCompanion c) =>
      (_db.update(_db.notes)..where((n) => n.id.equals(id))).write(
        c.copyWith(updatedAt: Value(_clock()), dirty: const Value(true)),
      );

  static String normalizeTags(List<String> tags) => tags
      .map((t) => t.trim().toLowerCase().replaceAll(',', ''))
      .where((t) => t.isNotEmpty)
      .toSet()
      .join(',');

  static List<String> splitTags(String tags) =>
      tags.split(',').where((t) => t.isNotEmpty).toList();
}
