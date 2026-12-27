import 'package:sembast/sembast.dart';

import '../domain/plan_category.dart';

/// Sembast-backed repository for customizable subject categories.
class CategoryRepository {
  CategoryRepository(this._db);

  final Database _db;
  final StoreRef<String, Map<String, Object?>> _store =
      stringMapStoreFactory.store('categories');

  Future<List<PlanCategory>> getAll({bool seedIfEmpty = true}) async {
    var records = await _store.find(
      _db,
      finder: Finder(sortOrders: [SortOrder('sortOrder')]),
    );

    if (records.isEmpty && seedIfEmpty) {
      await _db.transaction((txn) async {
        for (final cat in PlanCategory.defaults) {
          await _store.record(cat.id).put(txn, cat.toJson());
        }
      });
      records = await _store.find(
        _db,
        finder: Finder(sortOrders: [SortOrder('sortOrder')]),
      );
    }

    return records.map((r) => PlanCategory.fromJson(r.value)).toList();
  }

  Stream<List<PlanCategory>> watchAll() {
    final query = _store.query(
      finder: Finder(sortOrders: [SortOrder('sortOrder')]),
    );
    return query.onSnapshots(_db).map(
          (snapshots) =>
              snapshots.map((s) => PlanCategory.fromJson(s.value)).toList(),
        );
  }

  Future<void> upsert(PlanCategory category) async {
    await _store.record(category.id).put(_db, category.toJson());
  }

  Future<void> delete(String id) async {
    await _store.record(id).delete(_db);
  }
}
