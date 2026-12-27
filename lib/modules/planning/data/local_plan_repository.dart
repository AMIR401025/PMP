import 'package:sembast/sembast.dart';

import '../domain/entities/plan_item.dart';
import '../domain/repositories/plan_repository.dart';

/// Sembast-backed local persistence for plans.
class LocalPlanRepository implements PlanRepository {
  LocalPlanRepository(this._db);

  final Database _db;
  final StoreRef<String, Map<String, Object?>> _store =
      stringMapStoreFactory.store('plans');

  @override
  Future<List<PlanItem>> getAllPlans() async {
    final records = await _store.find(
      _db,
      finder: Finder(sortOrders: [
        SortOrder('sortOrder'),
        SortOrder('createdAt', false),
      ]),
    );
    return records.map((r) => PlanItem.fromJson(r.value)).toList();
  }

  @override
  Stream<List<PlanItem>> watchPlans() {
    final query = _store.query(
      finder: Finder(sortOrders: [
        SortOrder('sortOrder'),
        SortOrder('createdAt', false),
      ]),
    );
    return query.onSnapshots(_db).map(
          (snapshots) =>
              snapshots.map((s) => PlanItem.fromJson(s.value)).toList(),
        );
  }

  @override
  Future<void> upsertPlan(PlanItem item) async {
    await _store.record(item.id).put(_db, item.toJson());
  }

  @override
  Future<void> saveMany(List<PlanItem> items) async {
    await _db.transaction((txn) async {
      for (final item in items) {
        await _store.record(item.id).put(txn, item.toJson());
      }
    });
  }

  @override
  Future<void> deletePlan(String id) async {
    await _store.record(id).delete(_db);
  }
}
