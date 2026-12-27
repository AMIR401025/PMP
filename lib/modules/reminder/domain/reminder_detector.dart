import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';

/// Categorizes why a plan is surfaced in the in-app alert queue.
enum ReminderAlertKind {
  reminderDue,
  followUpDue,
}

/// An active due reminder or waiting follow-up alert for [item].
class ReminderAlert {
  const ReminderAlert({
    required this.item,
    required this.kind,
    required this.scheduledAt,
  });

  final PlanItem item;
  final ReminderAlertKind kind;
  final DateTime scheduledAt;
}

/// Evaluates active plans to find overdue/due reminders and waiting follow-ups.
class ReminderDetector {
  const ReminderDetector._();

  static List<ReminderAlert> collectDueAlerts(
    List<PlanItem> plans,
    DateTime now,
  ) {
    final alerts = <ReminderAlert>[];
    for (final item in plans) {
      if (item.isTerminal) continue;

      if (item.isFollowUpDue(now)) {
        alerts.add(
          ReminderAlert(
            item: item,
            kind: ReminderAlertKind.followUpDue,
            scheduledAt: item.followUpAt!,
          ),
        );
        continue;
      }

      if (item.reminderAt != null && !item.reminderAt!.isAfter(now)) {
        alerts.add(
          ReminderAlert(
            item: item,
            kind: ReminderAlertKind.reminderDue,
            scheduledAt: item.reminderAt!,
          ),
        );
      }
    }

    alerts.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return alerts;
  }
}
