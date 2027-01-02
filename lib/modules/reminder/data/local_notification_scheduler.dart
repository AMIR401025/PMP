import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/reminder/domain/notification_scheduler.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

NotificationScheduler createPlatformNotificationScheduler() =>
    LocalNotificationScheduler();

/// Offline Android local notification scheduler powered by AlarmManager
/// (`zonedSchedule` with `exactAllowWhileIdle` and Doze/boot persistence).
class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'pmpp_reminders';
  static const String _channelName = 'PMP Reminders & Follow-ups';
  static const String _channelDesc =
      'Scheduled task reminders and waiting follow-up alerts';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> init() async {
    if (!isSupported || _initialized) return;

    tz_data.initializeTimeZones();
    await _configureLocalTimeZone();

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_pmp'),
    );
    await _plugin.initialize(settings: initSettings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
      await androidPlugin.requestNotificationsPermission();
    }

    _initialized = true;
  }

  Future<void> _configureLocalTimeZone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
      return;
    } catch (_) {
      // Fallback by exact UTC offset (prefer Asia/Tehran for +03:30)
    }

    final deviceOffset = DateTime.now().timeZoneOffset;
    if (deviceOffset.inMinutes == 210) {
      tz.setLocalLocation(tz.getLocation('Asia/Tehran'));
      return;
    }
    for (final loc in tz.timeZoneDatabase.locations.values) {
      if (loc.currentTimeZone.offset == deviceOffset) {
        tz.setLocalLocation(loc);
        return;
      }
    }
    tz.setLocalLocation(tz.UTC);
  }

  @override
  Future<bool> requestPermissions({bool includeExactAlarm = true}) async {
    if (!isSupported) return false;
    await init();
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return false;
    var notifOk = await androidPlugin.areNotificationsEnabled() ?? false;
    if (!notifOk) {
      notifOk =
          await androidPlugin.requestNotificationsPermission() ?? false;
    }
    if (includeExactAlarm) {
      final canExact =
          await androidPlugin.canScheduleExactNotifications() ?? false;
      if (!canExact) {
        await androidPlugin.requestExactAlarmsPermission();
      }
    }
    return notifOk;
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    if (!isSupported) return false;
    await init();
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return false;
    return await androidPlugin.areNotificationsEnabled() ?? false;
  }

  @override
  Future<void> syncPlanNotifications(
    List<PlanItem> plans, {
    required String lang,
    DateTime? now,
  }) async {
    if (!isSupported) return;
    await init();

    final current = now ?? DateTime.now();
    await _plugin.cancelAllPendingNotifications();

    final isFa = lang == 'fa';
    for (final item in plans) {
      if (item.isTerminal) continue;

      if (item.reminderAt != null && item.reminderAt!.isAfter(current)) {
        await _scheduleZoned(
          id: stableId('rem_${item.id}'),
          when: item.reminderAt!,
          title: isFa ? 'یادآور برنامه • PMP' : 'Plan Reminder • PMP',
          body: item.title,
          payload: item.id,
          recurrence: item.recurrence,
        );
      }

      if (item.status == PlanStatus.waiting &&
          item.followUpAt != null &&
          item.followUpAt!.isAfter(current)) {
        final who = item.waitingFor == null || item.waitingFor!.isEmpty
            ? ''
            : ' (${item.waitingFor})';
        await _scheduleZoned(
          id: stableId('fup_${item.id}'),
          when: item.followUpAt!,
          title: isFa ? 'پیگیری کار منتظر پاسخ • PMP' : 'Follow-up Due • PMP',
          body: '${item.title}$who',
          payload: item.id,
        );
      }
    }
  }

  /// Builds a [tz.TZDateTime] guaranteed to preserve the exact device-local
  /// epoch instant for one-shot schedules (`UTC` avoids Android/IANA DST drift
  /// such as Iran +03:30 vs legacy +04:30 tables).
  static tz.TZDateTime buildScheduledDate(
    DateTime when, {
    PlanRecurrence recurrence = PlanRecurrence.none,
  }) {
    final localWhen = when.toLocal();
    if (recurrence == PlanRecurrence.none) {
      return tz.TZDateTime.fromMillisecondsSinceEpoch(
        tz.UTC,
        localWhen.millisecondsSinceEpoch,
      );
    }

    final location = tz.local;
    if (location.currentTimeZone.offset == localWhen.timeZoneOffset) {
      return tz.TZDateTime(
        location,
        localWhen.year,
        localWhen.month,
        localWhen.day,
        localWhen.hour,
        localWhen.minute,
        localWhen.second,
      );
    }
    return tz.TZDateTime.fromMillisecondsSinceEpoch(
      tz.UTC,
      localWhen.millisecondsSinceEpoch,
    );
  }

  Future<void> _scheduleZoned({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required String payload,
    PlanRecurrence recurrence = PlanRecurrence.none,
  }) async {
    final scheduled = buildScheduledDate(when, recurrence: recurrence);

    final components = switch (recurrence) {
      PlanRecurrence.daily => DateTimeComponents.time,
      PlanRecurrence.weekly => DateTimeComponents.dayOfWeekAndTime,
      _ => null,
    };

    if (components == null &&
        !scheduled.isAfter(tz.TZDateTime.now(scheduled.location))) {
      return;
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.max,
        priority: Priority.high,
        visibility: NotificationVisibility.public,
        category: AndroidNotificationCategory.reminder,
        playSound: true,
        enableVibration: true,
      ),
    );

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: components,
        payload: payload,
      );
    } on PlatformException {
      // Fallback if the user has not yet granted SCHEDULE_EXACT_ALARM on Android 14+.
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: components,
        payload: payload,
      );
    } on ArgumentError {
      // Guard against edge-case clock tick crossing scheduled second.
    }
  }

  @override
  Future<void> showInstantTestNotification({required String lang}) async {
    if (!isSupported) return;
    await requestPermissions();
    final isFa = lang == 'fa';
    await _plugin.show(
      id: 900001,
      title: isFa ? 'تست نوتیفیکیشن • PMP' : 'Notification Test • PMP',
      body: isFa
          ? 'یادآورهای آفلاین اندروید با موفقیت فعال هستند.'
          : 'Offline Android notifications are active and working.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.max,
          priority: Priority.high,
          visibility: NotificationVisibility.public,
        ),
      ),
    );
  }

  /// Computes a deterministic positive 31-bit notification ID from [key].
  static int stableId(String key) {
    var hash = 0x811c9dc5;
    for (final code in key.codeUnits) {
      hash ^= code;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}
