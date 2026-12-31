import 'package:pmpp/modules/reminder/domain/notification_scheduler.dart';

NotificationScheduler createPlatformNotificationScheduler() =>
    const NoOpNotificationScheduler();
