import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pmpp/app/app.dart';
import 'package:pmpp/core/storage/backup_service.dart';
import 'package:pmpp/modules/ai_planner/data/offline_ai_planner_engine.dart';
import 'package:pmpp/modules/categories/data/category_repository.dart';
import 'package:pmpp/modules/planning/data/local_plan_repository.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/security/data/security_repository.dart';
import 'package:pmpp/modules/settings/data/settings_repository.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  testWidgets(
    'Phase 6 System E2E: AI capture -> Waiting tab -> Dashboard -> Settings PIN & JSON Backup',
    (tester) async {
      final db = await databaseFactoryMemory.openDatabase('e2e_system.db');
      final planRepo = LocalPlanRepository(db);
      final catRepo = CategoryRepository(db);
      final settingsRepo = SettingsRepository(db);
      final securityRepo = SecurityRepository(db);
      final backupService = BackupService(db);
      final fixedNow = DateTime(2026, 12, 27, 10, 0);

      await tester.pumpWidget(
        PmppApp(
          planRepository: planRepo,
          categoryRepository: catRepo,
          settingsRepository: settingsRepo,
          securityRepository: securityRepo,
          backupService: backupService,
          aiEngine: const OfflineAiPlannerEngine(),
          clock: () => fixedNow,
        ),
      );

      // Allow Sembast async init streams to settle cleanly
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();

      // Dismiss first-launch onboarding tour via Skip ('رد کردن')
      await tester.tap(find.byKey(const Key('onboarding_skip_btn')));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      // 1. Open Unified Capture Sheet via '+' FAB -> AI tab
      await tester.tap(find.byIcon(CupertinoIcons.plus));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).first,
        'امروز مطالعه فصل ۳ بازیابی اطلاعات، ضمناً این هفته پروژه رزومه، همچنین برای رویداد منتظر جواب استادم',
      );
      await tester.tap(find.text('تحلیل و پیش‌نمایش'));
      await tester.pumpAndSettle();

      expect(find.text('تأیید و ثبت'), findsOneWidget);
      await tester.ensureVisible(find.text('تأیید و ثبت'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تأیید و ثبت'));

      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();

      final savedPlans = await tester.runAsync(() => planRepo.getAllPlans());
      expect(savedPlans!.length, 3);
      expect(
        savedPlans.where((p) => p.status == PlanStatus.waiting).length,
        1,
      );

      // 2. Navigate to Waiting tab and resolve the waiting task
      await tester.tap(find.text('در انتظار'));
      await tester.pumpAndSettle();
      expect(find.text('انجام‌شده'), findsAtLeastNWidgets(1));

      await tester.tap(find.text('انجام‌شده').first);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();

      // 3. Navigate to Dashboard tab -> Short-Term plan should be visible
      await tester.tap(find.text('داشبورد اهداف'));
      await tester.pumpAndSettle();
      expect(find.text('این هفته پروژه رزومه'), findsOneWidget);

      // 4. Verify JSON backup export preserves all plans & categories without PIN
      final exportedJson =
          await tester.runAsync(() => backupService.exportToJson());
      expect(exportedJson, contains('این هفته پروژه رزومه'));
      expect(exportedJson, isNot(contains('pinHash')));

      await tester.runAsync(() => db.close());
    },
  );
}
