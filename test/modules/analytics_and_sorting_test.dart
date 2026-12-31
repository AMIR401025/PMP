import 'package:flutter_test/flutter_test.dart';
import 'package:pmpp/modules/ai_planner/data/offline_ai_planner_engine.dart';
import 'package:pmpp/modules/ai_planner/domain/ai_planner_engine.dart';
import 'package:pmpp/modules/analytics/data/analytics_repository.dart';
import 'package:pmpp/modules/analytics/domain/analytics_service.dart';
import 'package:pmpp/modules/categories/domain/plan_category.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/planning/domain/services/plan_lifecycle_service.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  final today = DateTime(2026, 12, 27, 10, 0); // 6 Dey 1405

  PlanItem makePlan({
    required String id,
    String title = 'Plan',
    PlanHorizon horizon = PlanHorizon.daily,
    PlanStatus status = PlanStatus.todo,
    PlanPriority priority = PlanPriority.medium,
    DateTime? targetDate,
    DateTime? completedAt,
  }) {
    return PlanItem(
      id: id,
      title: title,
      horizon: horizon,
      status: status,
      priority: priority,
      targetDate: targetDate ?? DateTime(2026, 12, 27),
      createdAt: today,
      updatedAt: today,
      completedAt: completedAt,
    );
  }

  group('Calendar Surfacing & Priority Sorting', () {
    test('plansForDay surfaces due Short-Term & Long-Term goals on their targetDate',
        () {
      final daily = makePlan(id: 'd1', horizon: PlanHorizon.daily);
      final dueShortTerm = makePlan(
        id: 's1',
        horizon: PlanHorizon.shortTerm,
        targetDate: DateTime(2026, 12, 27),
      );
      final futureLongTerm = makePlan(
        id: 'l1',
        horizon: PlanHorizon.longTerm,
        targetDate: DateTime(2027, 1, 10),
      );

      final result = PlanLifecycleService.plansForDay(
        [daily, dueShortTerm, futureLongTerm],
        today,
      );
      expect(result.map((e) => e.id).toList(), ['d1', 's1']);
    });

    test('sortPlans orders active items by priority and pushes done/cancelled to bottom',
        () {
      final doneHigh = makePlan(
        id: 'done_high',
        status: PlanStatus.done,
        priority: PlanPriority.high,
      );
      final cancelledMed = makePlan(
        id: 'cancel_med',
        status: PlanStatus.cancelled,
        priority: PlanPriority.medium,
      );
      final todoLow = makePlan(
        id: 'todo_low',
        status: PlanStatus.todo,
        priority: PlanPriority.low,
      );
      final todoHigh = makePlan(
        id: 'todo_high',
        status: PlanStatus.todo,
        priority: PlanPriority.high,
      );
      final activeMed = makePlan(
        id: 'prog_med',
        status: PlanStatus.inProgress,
        priority: PlanPriority.medium,
      );

      final sorted = PlanLifecycleService.sortPlans([
        doneHigh,
        todoLow,
        cancelledMed,
        activeMed,
        todoHigh,
      ]);

      expect(
        sorted.map((e) => e.id).toList(),
        ['todo_high', 'prog_med', 'todo_low', 'done_high', 'cancel_med'],
      );
    });
  });

  group('Monthly & Yearly Analytics DB', () {
    test('persists completion logs and builds 12-month Jalali performance report',
        () async {
      final db = await databaseFactoryMemory.openDatabase('analytics_test.db');
      final repo = AnalyticsRepository(db);

      final p1 = makePlan(
        id: 'p1',
        status: PlanStatus.done,
        completedAt: DateTime(2026, 12, 27, 15, 0), // Dey 1405 (month 10)
      );
      final p2 = makePlan(
        id: 'p2',
        status: PlanStatus.done,
        completedAt: DateTime(2026, 12, 1, 15, 0), // Azar 1405 (month 9)
      );
      final active = makePlan(id: 'a1', status: PlanStatus.todo);

      await repo.recordCompletion(p1, p1.completedAt!);
      await repo.recordCompletion(p2, p2.completedAt!);

      final logs = await repo.getAll();
      expect(logs.length, 2);

      // Even if p2 is deleted from active plans, its completion log remains
      final report = AnalyticsService.buildReport(
        logs: logs,
        plans: [p1, active],
        now: today,
        lang: 'fa',
      );

      expect(report.yearLabel, '۱۴۰۵');
      expect(report.currentMonthCount, 1); // Dey
      expect(report.currentYearCount, 2); // Azar + Dey
      expect(report.monthlyBuckets.length, 12);
      expect(report.monthlyBuckets[8].completedCount, 1); // Azar (index 8)
      expect(report.monthlyBuckets[9].completedCount, 1); // Dey (index 9)
      expect(report.yearlyCompletionRate, 67); // 2 / (2 + 1)

      await db.close();
    });
  });

  group('AI Priority Detection', () {
    test('detects urgent Persian cues as PlanPriority.high', () async {
      const engine = OfflineAiPlannerEngine();
      final drafts = await engine.parse(
        AiParseRequest(
          rawText: 'امروز فوری ارسال پروژه دانشگاه',
          categories: PlanCategory.defaults,
          now: today,
          localeCode: 'fa',
        ),
      );
      expect(drafts.length, 1);
      expect(drafts.first.priority, PlanPriority.high);
    });
  });

  group('Automatic Past Unfinished Rollover', () {
    test(
        'includes every non-terminal status (todo, inProgress, waiting) and excludes done/cancelled',
        () {
      final yesterday = DateTime(2026, 12, 26, 9, 0);
      final pastTodo = makePlan(
        id: 'p_todo',
        status: PlanStatus.todo,
        targetDate: yesterday,
      );
      final pastInProgress = makePlan(
        id: 'p_prog',
        status: PlanStatus.inProgress,
        targetDate: yesterday,
      );
      final pastWaiting = makePlan(
        id: 'p_wait',
        status: PlanStatus.waiting,
        targetDate: yesterday,
      );
      final pastShortTerm = makePlan(
        id: 'p_short',
        horizon: PlanHorizon.shortTerm,
        status: PlanStatus.todo,
        targetDate: yesterday,
      );
      final unscheduledLongTerm = PlanItem(
        id: 'p_long_null',
        title: 'Unscheduled Goal',
        horizon: PlanHorizon.longTerm,
        status: PlanStatus.todo,
        createdAt: yesterday,
        updatedAt: yesterday,
      );
      final pastDone = makePlan(
        id: 'p_done',
        status: PlanStatus.done,
        targetDate: yesterday,
      );
      final pastCancelled = makePlan(
        id: 'p_cancel',
        status: PlanStatus.cancelled,
        targetDate: yesterday,
      );

      final candidates = PlanLifecycleService.findRolloverCandidates(
        [
          pastTodo,
          pastInProgress,
          pastWaiting,
          pastShortTerm,
          unscheduledLongTerm,
          pastDone,
          pastCancelled,
        ],
        today,
      );

      expect(
        candidates.map((e) => e.id).toList(),
        ['p_todo', 'p_prog', 'p_wait', 'p_short'],
      );
    });
  });
}
