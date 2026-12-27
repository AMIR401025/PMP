import 'package:flutter_test/flutter_test.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_enums.dart';
import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';
import 'package:pmpp/modules/reminder/domain/ics_generator.dart';
import 'package:pmpp/modules/reminder/domain/reminder_detector.dart';

void main() {
  final now = DateTime(2026, 12, 27, 14, 0);

  PlanItem makeItem({
    required String id,
    String title = 'Plan',
    PlanStatus status = PlanStatus.todo,
    DateTime? reminderAt,
    DateTime? followUpAt,
    DateTime? targetDate,
    String? waitingFor,
  }) {
    return PlanItem(
      id: id,
      title: title,
      status: status,
      reminderAt: reminderAt,
      followUpAt: followUpAt,
      targetDate: targetDate,
      waitingFor: waitingFor,
      createdAt: now,
      updatedAt: now,
    );
  }

  group('ReminderDetector', () {
    test('collects due reminders and follow-ups sorted chronologically, skipping terminal items',
        () {
      final overdueFollowUp = makeItem(
        id: 'w1',
        status: PlanStatus.waiting,
        waitingFor: 'Advisor',
        followUpAt: DateTime(2026, 12, 27, 9, 0),
      );
      final dueReminder = makeItem(
        id: 'r1',
        reminderAt: DateTime(2026, 12, 27, 13, 30),
      );
      final futureReminder = makeItem(
        id: 'r2',
        reminderAt: DateTime(2026, 12, 27, 18, 0),
      );
      final doneItem = makeItem(
        id: 'd1',
        status: PlanStatus.done,
        reminderAt: DateTime(2026, 12, 27, 8, 0),
      );

      final alerts = ReminderDetector.collectDueAlerts(
        [dueReminder, futureReminder, overdueFollowUp, doneItem],
        now,
      );

      expect(alerts.length, 2);
      expect(alerts[0].item.id, 'w1');
      expect(alerts[0].kind, ReminderAlertKind.followUpDue);
      expect(alerts[1].item.id, 'r1');
      expect(alerts[1].kind, ReminderAlertKind.reminderDue);
    });
  });

  group('IcsGenerator', () {
    test('builds valid RFC 5545 event with escaped characters and VALARM', () {
      final plan = makeItem(
        id: 'ev-1',
        title: 'Call advisor, confirm room; final',
        status: PlanStatus.waiting,
        waitingFor: 'Dr. Ahmadi',
        followUpAt: DateTime.utc(2026, 12, 28, 10, 0),
      );

      final ics = IcsGenerator.buildForPlan(
        plan,
        generatedAt: DateTime.utc(2026, 12, 27, 10, 0),
      );

      expect(ics, isNotNull);
      expect(ics, contains('BEGIN:VCALENDAR'));
      expect(ics, contains(r'SUMMARY:Call advisor\, confirm room\; final'));
      expect(ics, contains('DESCRIPTION:Waiting on: Dr. Ahmadi'));
      expect(ics, contains('TRIGGER:-PT5M'));
      expect(ics, contains('END:VCALENDAR'));
    });

    test('returns null when plan has no reminder, follow-up, or target date', () {
      final noDatePlan = makeItem(id: 'nd-1');
      expect(IcsGenerator.buildForPlan(noDatePlan), isNull);
    });
  });
}
