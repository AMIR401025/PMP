import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pmpp/app/controllers/pmpp_controllers.dart';
import 'package:pmpp/core/storage/backup_io_io.dart';
import 'package:pmpp/core/storage/backup_service.dart';
import 'package:pmpp/modules/analytics/data/analytics_repository.dart';
import 'package:pmpp/modules/categories/data/category_repository.dart';
import 'package:pmpp/modules/categories/domain/plan_category.dart';
import 'package:pmpp/modules/planning/data/local_plan_repository.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/reminder/data/local_notification_scheduler.dart';
import 'package:pmpp/modules/reminder/domain/notification_scheduler.dart';
import 'package:pmpp/modules/security/data/security_repository.dart';
import 'package:pmpp/modules/settings/data/settings_repository.dart';
import 'package:pmpp/modules/settings/domain/app_settings.dart';
import 'package:sembast/sembast_io.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class _SpyNotificationScheduler implements NotificationScheduler {
  int syncCount = 0;
  String? lastLang;
  List<PlanItem> lastPlans = const [];
  int permissionRequests = 0;
  int testNotifications = 0;

  @override
  bool get isSupported => true;

  @override
  Future<void> init() async {}

  @override
  Future<bool> areNotificationsEnabled() async => true;

  @override
  Future<bool> requestPermissions({bool includeExactAlarm = true}) async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> showInstantTestNotification({required String lang}) async {
    testNotifications++;
    lastLang = lang;
  }

  @override
  Future<void> syncPlanNotifications(
    List<PlanItem> plans, {
    required String lang,
    DateTime? now,
  }) async {
    syncCount++;
    lastLang = lang;
    lastPlans = List.of(plans);
  }
}

void main() {
  group('Android IO Database & Native Backup', () {
    test('Sembast IO persists plans, categories, analytics, security, and settings across reopen',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('pmpp_io_db_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final dbPath = p.join(tempDir.path, 'pmpp_android.db');
      final now = DateTime(2027, 1, 1, 9, 30);

      var db = await databaseFactoryIo.openDatabase(dbPath);
      final planRepo1 = LocalPlanRepository(db);
      final catRepo1 = CategoryRepository(db);
      final analyticsRepo1 = AnalyticsRepository(db);
      final settingsRepo1 = SettingsRepository(db);
      final securityRepo1 = SecurityRepository(db);

      await catRepo1.getAll();
      await settingsRepo1.save(
        const AppSettings(localeCode: 'en', themeMode: ThemeMode.dark),
      );
      await securityRepo1.enablePin('2580');
      final item = PlanItem(
        id: 'android_plan_1',
        title: 'Android DB Persistence Check',
        horizon: PlanHorizon.shortTerm,
        categoryId: 'cat_project',
        status: PlanStatus.done,
        priority: PlanPriority.high,
        progress: 100,
        targetDate: now,
        reminderAt: now.add(const Duration(hours: 2)),
        createdAt: now,
        updatedAt: now,
        completedAt: now,
      );
      await planRepo1.upsertPlan(item);
      await analyticsRepo1.recordCompletion(item, now);
      await db.close();

      // Reopen exact same database file on disk
      db = await databaseFactoryIo.openDatabase(dbPath);
      final planRepo2 = LocalPlanRepository(db);
      final catRepo2 = CategoryRepository(db);
      final analyticsRepo2 = AnalyticsRepository(db);
      final settingsRepo2 = SettingsRepository(db);
      final securityRepo2 = SecurityRepository(db);

      final loadedPlans = await planRepo2.getAllPlans();
      expect(loadedPlans.length, 1);
      expect(loadedPlans.first.title, 'Android DB Persistence Check');
      expect(loadedPlans.first.priority, PlanPriority.high);

      final loadedCats = await catRepo2.getAll(seedIfEmpty: false);
      expect(loadedCats.length, PlanCategory.defaults.length);

      final loadedLogs = await analyticsRepo2.getAll();
      expect(loadedLogs.length, 1);
      expect(loadedLogs.first.planId, 'android_plan_1');

      final loadedSettings = await settingsRepo2.load();
      expect(loadedSettings.localeCode, 'en');
      expect(loadedSettings.themeMode, ThemeMode.dark);

      expect(await securityRepo2.verifyPin('2580'), isTrue);
      expect(await securityRepo2.verifyPin('0000'), isFalse);

      // Export & restore JSON backup via native backup directory helper
      final backupJson = await BackupService(db).exportToJson(exportedAt: now);
      await writeBackupFileToDirectory(
        tempDir,
        filename: 'pmpp-backup-test.json',
        jsonContent: backupJson,
      );
      final readBack = await readLatestBackupFromDirectory(tempDir);
      expect(readBack, isNotNull);
      expect(readBack, contains('Android DB Persistence Check'));

      await db.close();
    });
  });

  group('Android Notification Scheduler Integration', () {
    test('LocalNotificationScheduler.stableId produces unique positive 31-bit IDs',
        () {
      final remId = LocalNotificationScheduler.stableId('rem_task_1');
      final fupId = LocalNotificationScheduler.stableId('fup_task_1');
      expect(remId, greaterThan(0));
      expect(fupId, greaterThan(0));
      expect(remId, isNot(equals(fupId)));
      expect(
        LocalNotificationScheduler.stableId('rem_task_1'),
        equals(remId),
      );
    });

    test('buildScheduledDate preserves exact local epoch instant with UTC zone',
        () {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Tehran'));

      final winter = DateTime(2027, 1, 2, 19, 20);
      final summer = DateTime(2027, 6, 15, 19, 20);
      final scheduledWinter = LocalNotificationScheduler.buildScheduledDate(
        winter,
      );
      final scheduledSummer = LocalNotificationScheduler.buildScheduledDate(
        summer,
      );

      expect(scheduledWinter.location, tz.UTC);
      expect(
        scheduledWinter.millisecondsSinceEpoch,
        winter.millisecondsSinceEpoch,
      );
      expect(scheduledSummer.location, tz.UTC);
      expect(
        scheduledSummer.millisecondsSinceEpoch,
        summer.millisecondsSinceEpoch,
      );
    });

    test('PlanningController syncs notifications on init, mutations, and locale changes',
        () async {
      final tempDir =
          await Directory.systemTemp.createTemp('pmpp_notif_ctrl_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final db =
          await databaseFactoryIo.openDatabase(p.join(tempDir.path, 't.db'));
      final spy = _SpyNotificationScheduler();
      final now = DateTime(2027, 1, 1, 10, 0);

      final ctrl = PlanningController(
        planRepository: LocalPlanRepository(db),
        categoryRepository: CategoryRepository(db),
        analyticsRepository: AnalyticsRepository(db),
        notificationScheduler: spy,
        clock: () => now,
      );

      await ctrl.init();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(ctrl.supportsLocalNotifications, isTrue);
      expect(spy.syncCount, greaterThanOrEqualTo(1));

      await ctrl.createPlan(
        title: 'آلارم پروژه اندروید',
        reminderAt: now.add(const Duration(hours: 3)),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(spy.lastPlans.length, 1);
      expect(spy.lastPlans.first.title, 'آلارم پروژه اندروید');

      ctrl.syncNotificationLocale('en');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(spy.lastLang, 'en');

      expect(await ctrl.requestNotificationPermissions(), isTrue);
      expect(spy.permissionRequests, 2); // 1 from createPlan with reminder + 1 explicit

      await ctrl.sendTestNotification('fa');
      expect(spy.testNotifications, 1);

      // Dismissing an active due reminder clears reminderAt and re-syncs
      await ctrl.createPlan(
        title: 'Due alert check',
        reminderAt: now.subtract(const Duration(minutes: 5)),
      );
      expect(ctrl.dueAlerts.length, 1);
      await ctrl.dismissReminderAlert(ctrl.dueAlerts.first);
      expect(ctrl.dueAlerts, isEmpty);

      ctrl.dispose();
      await db.close();
    });
  });
}
