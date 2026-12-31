import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/reminder/domain/notification_scheduler.dart';
import 'package:web/web.dart' as web;

NotificationScheduler createPlatformNotificationScheduler() =>
    WebNotificationScheduler();

/// Web & iOS 16.4+ Home Screen PWA notification scheduler using the browser
/// `Notification` API, Service Worker `showNotification`, and foreground timers.
class WebNotificationScheduler implements NotificationScheduler {
  final List<Timer> _timers = [];
  final Set<String> _deliveredKeys = {};

  bool get _hasNotificationApi => globalContext.has('Notification');

  @override
  bool get isSupported => _hasNotificationApi;

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermissions({bool includeExactAlarm = true}) async {
    if (!_hasNotificationApi) return false;
    try {
      if (web.Notification.permission == 'granted') return true;
      final result = await web.Notification.requestPermission().toDart;
      return result.toDart == 'granted';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    if (!_hasNotificationApi) return false;
    try {
      return web.Notification.permission == 'granted';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> syncPlanNotifications(
    List<PlanItem> plans, {
    required String lang,
    DateTime? now,
  }) async {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();

    if (!_hasNotificationApi) return;
    final granted = await areNotificationsEnabled();
    if (!granted) return;

    final current = now ?? DateTime.now();
    final isFa = lang == 'fa';

    for (final item in plans) {
      if (item.isTerminal) continue;

      if (item.reminderAt != null) {
        _scheduleWebTimer(
          key: 'rem_${item.id}_${item.reminderAt!.millisecondsSinceEpoch}',
          when: item.reminderAt!,
          current: current,
          title: isFa ? 'یادآور برنامه • PMP' : 'Plan Reminder • PMP',
          body: item.title,
        );
      }

      if (item.status == PlanStatus.waiting && item.followUpAt != null) {
        final who = item.waitingFor == null || item.waitingFor!.isEmpty
            ? ''
            : ' (${item.waitingFor})';
        _scheduleWebTimer(
          key: 'fup_${item.id}_${item.followUpAt!.millisecondsSinceEpoch}',
          when: item.followUpAt!,
          current: current,
          title: isFa ? 'پیگیری کار منتظر پاسخ • PMP' : 'Follow-up Due • PMP',
          body: '${item.title}$who',
        );
      }
    }
  }

  void _scheduleWebTimer({
    required String key,
    required DateTime when,
    required DateTime current,
    required String title,
    required String body,
  }) {
    if (_deliveredKeys.contains(key)) return;
    final delay = when.difference(current);
    if (delay.isNegative || delay.inSeconds == 0) {
      // Fire once if due within the last 10 minutes while the PWA wakes/opens.
      if (delay.abs() <= const Duration(minutes: 10)) {
        _deliveredKeys.add(key);
        unawaited(_showBrowserNotification(title: title, body: body, tag: key));
      }
      return;
    }

    if (delay > const Duration(days: 7)) return;

    _timers.add(
      Timer(delay, () {
        if (_deliveredKeys.add(key)) {
          unawaited(
            _showBrowserNotification(title: title, body: body, tag: key),
          );
        }
      }),
    );
  }

  @override
  Future<void> showInstantTestNotification({required String lang}) async {
    final granted = await requestPermissions();
    if (!granted) return;
    final isFa = lang == 'fa';
    await _showBrowserNotification(
      title: isFa ? 'تست نوتیفیکیشن • PMP' : 'Notification Test • PMP',
      body: isFa
          ? 'اعلان‌های مرورگر و آیفون برای این دستگاه فعال شدند.'
          : 'Browser & iPhone PWA notifications are active.',
      tag: 'pmp_test_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  Future<void> _showBrowserNotification({
    required String title,
    required String body,
    required String tag,
  }) async {
    try {
      final options = web.NotificationOptions(
        body: body,
        icon: 'icons/Icon-192.png',
        badge: 'icons/Icon-192.png',
        tag: tag,
      );
      if (web.window.navigator.serviceWorker.controller != null) {
        final reg = await web.window.navigator.serviceWorker.ready.toDart;
        await reg.showNotification(title, options).toDart;
        return;
      }
      web.Notification(title, options);
    } catch (_) {
      try {
        web.Notification(title, web.NotificationOptions(body: body, tag: tag));
      } catch (_) {}
    }
  }
}
