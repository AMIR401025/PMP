import '../entities/plan_item.dart';

/// Persistence contract for plans, decoupled from storage engine.
abstract class PlanRepository {
  Future<List<PlanItem>> getAllPlans();
  Stream<List<PlanItem>> watchPlans();
  Future<void> upsertPlan(PlanItem item);
  Future<void> saveMany(List<PlanItem> items);
  Future<void> deletePlan(String id);
}
