import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';

/// Platform-agnostic contract for scheduling offline plan & follow-up alerts.
abstract class NotificationScheduler {
  bool get isSupported;

  Future<void> init();

  Future<bool> requestPermissions({bool includeExactAlarm = true});

  Future<bool> areNotificationsEnabled();

  Future<void> syncPlanNotifications(
    List<PlanItem> plans, {
    required String lang,
    DateTime? now,
  });

  Future<void> showInstantTestNotification({required String lang});
}

/// Safe fallback scheduler used in Web PWA and unit/widget tests.
class NoOpNotificationScheduler implements NotificationScheduler {
  const NoOpNotificationScheduler();

  @override
  bool get isSupported => false;

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermissions({bool includeExactAlarm = true}) async =>
      false;

  @override
  Future<bool> areNotificationsEnabled() async => false;

  @override
  Future<void> syncPlanNotifications(
    List<PlanItem> plans, {
    required String lang,
    DateTime? now,
  }) async {}

  @override
  Future<void> showInstantTestNotification({required String lang}) async {}
}
