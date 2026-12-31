import 'package:flutter/widgets.dart';
import 'package:pmpp/app/app.dart';
import 'package:pmpp/core/storage/app_database.dart';
import 'package:pmpp/core/storage/backup_service.dart';
import 'package:pmpp/modules/ai_planner/data/offline_ai_planner_engine.dart';
import 'package:pmpp/modules/analytics/data/analytics_repository.dart';
import 'package:pmpp/modules/categories/data/category_repository.dart';
import 'package:pmpp/modules/planning/data/local_plan_repository.dart';
import 'package:pmpp/modules/reminder/data/platform_notification_scheduler.dart';
import 'package:pmpp/modules/security/data/security_repository.dart';
import 'package:pmpp/modules/settings/data/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await AppDatabase.open();
  final notificationScheduler = createPlatformNotificationScheduler();
  await notificationScheduler.init();

  runApp(
    PmppApp(
      planRepository: LocalPlanRepository(db),
      categoryRepository: CategoryRepository(db),
      settingsRepository: SettingsRepository(db),
      securityRepository: SecurityRepository(db),
      analyticsRepository: AnalyticsRepository(db),
      backupService: BackupService(db),
      notificationScheduler: notificationScheduler,
      aiEngine: const OfflineAiPlannerEngine(),
    ),
  );
}
