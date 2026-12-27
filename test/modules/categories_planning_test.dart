import 'package:flutter_test/flutter_test.dart';
import 'package:pmpp/modules/categories/data/category_repository.dart';
import 'package:pmpp/modules/categories/domain/plan_category.dart';
import 'package:pmpp/modules/planning/data/local_plan_repository.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/planning/domain/entities/sub_task.dart';
import 'package:pmpp/modules/planning/domain/services/plan_lifecycle_service.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  group('CategoryRepository', () {
    test('seeds default categories once and supports custom CRUD', () async {
      final db = await databaseFactoryMemory.openDatabase('cat_test.db');
      final repo = CategoryRepository(db);

      final seeded = await repo.getAll();
      expect(seeded.length, PlanCategory.defaults.length);
      expect(seeded.first.localizedName('fa'), 'دانشگاه و درس');
      expect(seeded.first.localizedName('en'), 'Study & Uni');

      await repo.upsert(
        const PlanCategory(
          id: 'cat_custom',
          nameFa: 'ورزش',
          nameEn: 'Fitness',
          colorHex: 0xFFFF3B30,
          iconKey: 'heart',
          sortOrder: 9,
        ),
      );
      final afterAdd = await repo.getAll();
      expect(afterAdd.length, PlanCategory.defaults.length + 1);

      await repo.delete('cat_custom');
      expect((await repo.getAll()).length, PlanCategory.defaults.length);
      await db.close();
    });
  });

  group('LocalPlanRepository & PlanLifecycleService', () {
    final now = DateTime(2026, 12, 27, 10, 0);

    test('persists plans with categoryId and computes dashboard stats', () async {
      final db = await databaseFactoryMemory.openDatabase('plan_test.db');
      final repo = LocalPlanRepository(db);

      final goal1 = PlanItem(
        id: 'g1',
        title: 'Pass Information Retrieval',
        horizon: PlanHorizon.longTerm,
        categoryId: 'cat_study',
        status: PlanStatus.inProgress,
        createdAt: now,
        updatedAt: now,
      );
      final child1 = PlanItem(
        id: 'c1',
        title: 'Study Ch 1',
        horizon: PlanHorizon.daily,
        categoryId: 'cat_study',
        parentId: 'g1',
        status: PlanStatus.done,
        progress: 100,
        createdAt: now,
        updatedAt: now,
      );
      final child2 = PlanItem(
        id: 'c2',
        title: 'Study Ch 2',
        horizon: PlanHorizon.daily,
        categoryId: 'cat_study',
        parentId: 'g1',
        status: PlanStatus.todo,
        createdAt: now,
        updatedAt: now,
      );
      final goal2 = PlanItem(
        id: 'g2',
        title: 'Finish PMPP v1',
        horizon: PlanHorizon.shortTerm,
        categoryId: 'cat_project',
        status: PlanStatus.done,
        progress: 100,
        createdAt: now,
        updatedAt: now,
      );

      await repo.saveMany([goal1, child1, child2, goal2]);
      final loaded = await repo.getAllPlans();
      expect(loaded.length, 4);

      final summary = PlanLifecycleService.computeDashboardSummary(loaded);
      expect(summary.activeGoalCount, 1);
      expect(summary.completedCount, 1);
      expect(summary.inProgressCount, 1);
      expect(summary.categoryProgress['cat_study'], 50);
      expect(summary.categoryProgress['cat_project'], 100);
      expect(summary.averageProgress, 75);

      await db.close();
    });

    test('handles rollover, subtasks, waiting status, and monthly recurrence', () {
      final past = PlanItem(
        id: 'old',
        title: 'Yesterday task',
        horizon: PlanHorizon.daily,
        status: PlanStatus.inProgress,
        targetDate: DateTime(2026, 12, 26),
        createdAt: DateTime(2026, 12, 26),
        updatedAt: DateTime(2026, 12, 26),
      );
      expect(
        PlanLifecycleService.findRolloverCandidates([past], now).length,
        1,
      );

      final withSubs = past.copyWith(
        subtasks: const [
          SubTask(id: 's1', title: 'Step 1'),
          SubTask(id: 's2', title: 'Step 2'),
        ],
      );
      final step1Done = PlanLifecycleService.toggleSubTask(withSubs, 's1', now);
      expect(step1Done.effectiveProgress, 50);
      expect(step1Done.status, PlanStatus.inProgress);

      final waiting = PlanLifecycleService.applyStatusChange(
        past,
        PlanStatus.waiting,
        now,
        waitingFor: 'Professor',
      );
      expect(waiting.status, PlanStatus.waiting);
      expect(waiting.waitingFor, 'Professor');
      expect(waiting.followUpAt, now.add(const Duration(days: 2)));

      final jan31 = PlanItem(
        id: 'r1',
        title: 'Monthly review',
        targetDate: DateTime(2026, 1, 31, 9, 0),
        recurrence: PlanRecurrence.monthly,
        status: PlanStatus.done,
        createdAt: now,
        updatedAt: now,
      );
      final next = PlanLifecycleService.buildNextRecurrence(
        completedItem: jan31,
        newId: 'r2',
        now: now,
      );
      expect(next?.targetDate, DateTime(2026, 2, 28, 9, 0));
    });
  });
}
