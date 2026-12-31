import 'package:sembast/sembast.dart';
import 'package:pmpp/modules/analytics/domain/completion_record.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';

/// Dedicated Sembast store (`completion_logs`) persisting historical completion
/// records for monthly and yearly performance dashboards.
class AnalyticsRepository {
  AnalyticsRepository(this._db);

  final Database _db;
  final StoreRef<String, Map<String, Object?>> _store =
      stringMapStoreFactory.store('completion_logs');

  Future<List<CompletionRecord>> getAll() async {
    final records = await _store.find(
      _db,
      finder: Finder(sortOrders: [SortOrder('completedAt', false)]),
    );
    return records.map((r) => CompletionRecord.fromJson(r.value)).toList();
  }

  Stream<List<CompletionRecord>> watchAll() {
    final query = _store.query(
      finder: Finder(sortOrders: [SortOrder('completedAt', false)]),
    );
    return query.onSnapshots(_db).map(
          (snaps) =>
              snaps.map((s) => CompletionRecord.fromJson(s.value)).toList(),
        );
  }

  Future<void> recordCompletion(PlanItem item, DateTime completedAt) async {
    final dayKey =
        '${completedAt.year}-${completedAt.month}-${completedAt.day}';
    final id = '${item.id}_$dayKey';
    final entry = CompletionRecord(
      id: id,
      planId: item.id,
      title: item.title,
      categoryId: item.categoryId,
      horizonName: item.horizon.name,
      completedAt: completedAt,
    );
    await _store.record(id).put(_db, entry.toJson());
  }

  Future<void> removeForPlanOnDay(String planId, DateTime day) async {
    final id = '${planId}_${day.year}-${day.month}-${day.day}';
    await _store.record(id).delete(_db);
  }
}
