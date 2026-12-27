import 'package:pmpp/modules/planning/domain/entities/plan_item.dart';

/// Generates RFC 5545 (.ics) calendar events with VALARM so iOS Safari PWA
/// users can hand off offline lock-screen alarms directly to Apple Calendar.
class IcsGenerator {
  const IcsGenerator._();

  /// Builds an `.ics` payload for [item] using its reminder, follow-up, or
  /// target date. Returns `null` if no date exists on [item].
  static String? buildForPlan(PlanItem item, {DateTime? generatedAt}) {
    final scheduled = item.reminderAt ?? item.followUpAt ?? item.targetDate;
    if (scheduled == null) return null;

    final descriptionParts = <String>[
      if (item.notes.trim().isNotEmpty) item.notes.trim(),
      if (item.waitingFor != null && item.waitingFor!.trim().isNotEmpty)
        'Waiting on: ${item.waitingFor!.trim()}',
    ];

    return buildEvent(
      uid: item.id,
      title: item.title,
      startTime: scheduled,
      description: descriptionParts.join('\n'),
      generatedAt: generatedAt,
    );
  }

  /// Builds a valid RFC 5545 VCALENDAR string with an attached VALARM.
  static String buildEvent({
    required String uid,
    required String title,
    required DateTime startTime,
    String? description,
    int durationMinutes = 30,
    int alarmMinutesBefore = 5,
    DateTime? generatedAt,
  }) {
    final utcStart = startTime.toUtc();
    final utcEnd = utcStart.add(Duration(minutes: durationMinutes));
    final stampUtc = (generatedAt ?? DateTime.now()).toUtc();

    final lines = <String>[
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:-//PMPP//Program Management Plan Project//EN',
      'CALSCALE:GREGORIAN',
      'METHOD:PUBLISH',
      'BEGIN:VEVENT',
      'UID:${_escape(uid)}@pmpp.app',
      'DTSTAMP:${_formatUtc(stampUtc)}',
      'DTSTART:${_formatUtc(utcStart)}',
      'DTEND:${_formatUtc(utcEnd)}',
      'SUMMARY:${_escape(title)}',
      if (description != null && description.trim().isNotEmpty)
        'DESCRIPTION:${_escape(description.trim())}',
      'BEGIN:VALARM',
      'TRIGGER:-PT${alarmMinutesBefore}M',
      'ACTION:DISPLAY',
      'DESCRIPTION:${_escape(title)}',
      'END:VALARM',
      'END:VEVENT',
      'END:VCALENDAR',
    ];

    return '${lines.join('\r\n')}\r\n';
  }

  static String _formatUtc(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$y$m${d}T$hh$mm${ss}Z';
  }

  static String _escape(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('\r\n', r'\n')
        .replaceAll('\n', r'\n')
        .replaceAll(',', r'\,')
        .replaceAll(';', r'\;');
  }
}
