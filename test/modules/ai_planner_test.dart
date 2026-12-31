import 'package:flutter_test/flutter_test.dart';
import 'package:pmpp/modules/ai_planner/data/offline_ai_planner_engine.dart';
import 'package:pmpp/modules/ai_planner/domain/ai_planner_engine.dart';
import 'package:pmpp/modules/categories/domain/plan_category.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';

void main() {
  const engine = OfflineAiPlannerEngine();
  final now = DateTime(2026, 12, 27, 11, 0);

  group('OfflineAiPlannerEngine', () {
    test('parses multi-clause Persian sentence with horizon, status, and category',
        () async {
      final drafts = await engine.parse(
        AiParseRequest(
          rawText:
              'فردا مطالعه فصل ۲ بازیابی اطلاعات، ضمناً برای رویداد منتظر جواب استادم',
          categories: PlanCategory.defaults,
          now: now,
          localeCode: 'fa',
        ),
      );

      expect(drafts.length, 2);

      expect(drafts[0].horizon, PlanHorizon.daily);
      expect(drafts[0].targetDate, DateTime(2026, 12, 28));
      expect(drafts[0].categoryId, 'cat_study');
      expect(drafts[0].status, PlanStatus.inProgress);

      expect(drafts[1].status, PlanStatus.waiting);
      expect(drafts[1].categoryId, 'cat_event');
      expect(drafts[1].waitingFor, isNotNull);
      expect(drafts[1].followUpAt, isNotNull);
    });

    test('matches user-defined custom categories dynamically', () async {
      final customCategories = [
        ...PlanCategory.defaults,
        const PlanCategory(
          id: 'cat_gym',
          nameFa: 'بدنسازی',
          nameEn: 'Workout',
          colorHex: 0xFFFF3B30,
          iconKey: 'heart',
        ),
      ];

      final drafts = await engine.parse(
        AiParseRequest(
          rawText: 'امروز برنامه بدنسازی',
          categories: customCategories,
          now: now,
          localeCode: 'fa',
        ),
      );

      expect(drafts.length, 1);
      expect(drafts.first.categoryId, 'cat_gym');
    });

    test('extracts inline subtasks and parses English recurring long-term plans',
        () async {
      final drafts = await engine.parse(
        AiParseRequest(
          rawText:
              'This week finish PMPP project steps: Design + Coding + Testing, also every week review goals',
          categories: PlanCategory.defaults,
          now: now,
          localeCode: 'en',
        ),
      );

      expect(drafts.length, 2);
      expect(drafts[0].horizon, PlanHorizon.shortTerm);
      expect(drafts[0].categoryId, 'cat_project');
      expect(drafts[0].subtaskTitles, ['Design', 'Coding', 'Testing']);

      expect(drafts[1].recurrence, PlanRecurrence.weekly);
      expect(drafts[1].horizon, PlanHorizon.shortTerm);
    });

    test('extracts reminderAt from Persian and English time and reminder cues',
        () async {
      final drafts = await engine.parse(
        AiParseRequest(
          rawText:
              'فردا ساعت ۱۸:۳۰ یادآور تماس با استاد، also tomorrow remind me at 5 pm review slides',
          categories: PlanCategory.defaults,
          now: now,
          localeCode: 'fa',
        ),
      );

      expect(drafts.length, 2);
      expect(drafts[0].reminderAt, DateTime(2026, 12, 28, 18, 30));
      expect(drafts[1].reminderAt, DateTime(2026, 12, 28, 17, 0));
    });

    test('runs offline in under 50ms with zero blocking overhead', () async {
      final sw = Stopwatch()..start();
      await engine.parse(
        AiParseRequest(
          rawText:
              'فردا تحقیق وب، پس‌فردا مطالعه فصل اول، هفته آینده جلسه پروژه، امسال تکمیل رزومه',
          categories: PlanCategory.defaults,
          now: now,
          localeCode: 'fa',
        ),
      );
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(50));
    });
  });
}
