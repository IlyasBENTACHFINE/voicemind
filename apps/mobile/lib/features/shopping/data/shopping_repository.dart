import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';

class ShoppingListSummary {
  const ShoppingListSummary(this.list, this.total, this.remaining);
  final ShoppingListRow list;
  final int total;
  final int remaining;
}

final shoppingRepositoryProvider = Provider<ShoppingRepository>(
  (ref) =>
      ShoppingRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

class ShoppingRepository {
  ShoppingRepository(this._db, this._clock);

  final AppDatabase _db;
  final DateTime Function() _clock;

  Stream<List<ShoppingListSummary>> watchLists() {
    final lists = _db.select(_db.shoppingLists)
      ..where((l) => l.deletedAt.isNull())
      ..orderBy([(l) => OrderingTerm.desc(l.updatedAt)]);
    final items = _db.select(_db.shoppingItems)
      ..where((i) => i.deletedAt.isNull());
    return lists.watch().asyncMap((ls) async {
      final all = await items.get();
      return [
        for (final l in ls)
          ShoppingListSummary(
            l,
            all.where((i) => i.listId == l.id).length,
            all.where((i) => i.listId == l.id && !i.checked).length,
          ),
      ];
    });
  }

  Stream<ShoppingListRow?> watchList(String id) => (_db.select(
    _db.shoppingLists,
  )..where((l) => l.id.equals(id))).watchSingleOrNull();

  Stream<List<ShoppingItemRow>> watchItems(String listId) =>
      (_db.select(_db.shoppingItems)
            ..where((i) => i.listId.equals(listId) & i.deletedAt.isNull())
            ..orderBy([
              (i) => OrderingTerm.asc(i.checked),
              (i) => OrderingTerm.asc(i.position),
            ]))
          .watch();

  Future<String> createList(
    String name, {
    List<String> items = const [],
    String? sourceCaptureId,
  }) => _db.transaction(() async {
    final id = newId();
    final now = _clock();
    await _db
        .into(_db.shoppingLists)
        .insert(
          ShoppingListsCompanion.insert(
            id: Value(id),
            name: name.trim(),
            sourceCaptureId: Value(sourceCaptureId),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    for (var i = 0; i < items.length; i++) {
      await addItem(id, items[i], position: i);
    }
    return id;
  });

  Future<void> renameList(String id, String name) =>
      (_db.update(_db.shoppingLists)..where((l) => l.id.equals(id))).write(
        ShoppingListsCompanion(
          name: Value(name.trim()),
          updatedAt: Value(_clock()),
          dirty: const Value(true),
        ),
      );

  Future<void> deleteList(String id) => _db.transaction(() async {
    final now = _clock();
    await (_db.update(_db.shoppingLists)..where((l) => l.id.equals(id))).write(
      ShoppingListsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
    await (_db.update(
      _db.shoppingItems,
    )..where((i) => i.listId.equals(id))).write(
      ShoppingItemsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        dirty: const Value(true),
      ),
    );
  });

  Future<void> addItem(String listId, String name, {int? position}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final now = _clock();
    await _db
        .into(_db.shoppingItems)
        .insert(
          ShoppingItemsCompanion.insert(
            listId: listId,
            name: trimmed,
            position: Value(position ?? now.millisecondsSinceEpoch ~/ 1000),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    await _touch(listId);
  }

  Future<void> toggle(ShoppingItemRow item) async {
    await (_db.update(
      _db.shoppingItems,
    )..where((i) => i.id.equals(item.id))).write(
      ShoppingItemsCompanion(
        checked: Value(!item.checked),
        updatedAt: Value(_clock()),
        dirty: const Value(true),
      ),
    );
    await _touch(item.listId);
  }

  Future<void> deleteItem(ShoppingItemRow item) =>
      (_db.update(_db.shoppingItems)..where((i) => i.id.equals(item.id))).write(
        ShoppingItemsCompanion(
          deletedAt: Value(_clock()),
          updatedAt: Value(_clock()),
          dirty: const Value(true),
        ),
      );

  Future<void> clearChecked(String listId) =>
      (_db.update(
        _db.shoppingItems,
      )..where((i) => i.listId.equals(listId) & i.checked.equals(true))).write(
        ShoppingItemsCompanion(
          deletedAt: Value(_clock()),
          updatedAt: Value(_clock()),
          dirty: const Value(true),
        ),
      );

  Future<void> _touch(String listId) =>
      (_db.update(_db.shoppingLists)..where((l) => l.id.equals(listId))).write(
        ShoppingListsCompanion(
          updatedAt: Value(_clock()),
          dirty: const Value(true),
        ),
      );
}
