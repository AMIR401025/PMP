import 'package:shamsi_date/shamsi_date.dart';

import 'app_date_formatter.dart';

/// Represents a single day cell in a localized monthly calendar grid.
class CalendarDayCell {
  const CalendarDayCell({
    required this.date,
    required this.displayNumber,
  });

  final DateTime date;
  final String displayNumber;
}

/// Pure calendar grid builder supporting 100% Jalali months (`fa`, Saturday-first)
/// and 100% Gregorian months (`en`, Sunday-first).
class CalendarGridService {
  const CalendarGridService._();

  /// Returns the month title, weekday headers, leading empty slots, and day cells
  /// for the month containing [anchorDate] in the active [lang].
  static ({
    String headerTitle,
    List<String> weekdayHeaders,
    int leadingEmptyCells,
    List<CalendarDayCell> days,
  }) buildMonthGrid({
    required DateTime anchorDate,
    required String lang,
  }) {
    if (lang == 'fa') {
      final j = Jalali.fromDateTime(anchorDate.toLocal());
      final firstOfMonth = Jalali(j.year, j.month, 1);
      final monthLen = firstOfMonth.monthLength;
      // shamsi_date weekDay: Saturday=1 .. Friday=7
      final leading = firstOfMonth.weekDay - 1;

      final days = List<CalendarDayCell>.generate(monthLen, (i) {
        final dayJalali = Jalali(j.year, j.month, i + 1);
        return CalendarDayCell(
          date: dayJalali.toDateTime(),
          displayNumber: AppDateFormatter.localizeDigits('${i + 1}', 'fa'),
        );
      });

      return (
        headerTitle: AppDateFormatter.localizeDigits(
          '${AppDateFormatter.persianMonths[j.month - 1]} ${j.year}',
          'fa',
        ),
        weekdayHeaders: AppDateFormatter.persianWeekdayShort,
        leadingEmptyCells: leading,
        days: days,
      );
    }

    final local = anchorDate.toLocal();
    final firstOfMonth = DateTime(local.year, local.month, 1);
    final monthLen = DateTime(local.year, local.month + 1, 0).day;
    // DateTime.weekday: Mon=1..Sun=7 -> Sunday-first offset is weekday % 7
    final leading = firstOfMonth.weekday % 7;

    final days = List<CalendarDayCell>.generate(monthLen, (i) {
      final dayDate = DateTime(local.year, local.month, i + 1);
      return CalendarDayCell(
        date: dayDate,
        displayNumber: '${i + 1}',
      );
    });

    return (
      headerTitle: AppDateFormatter.formatMonthYear(firstOfMonth, 'en'),
      weekdayHeaders: AppDateFormatter.englishWeekdayShort,
      leadingEmptyCells: leading,
      days: days,
    );
  }

  /// Shifts [anchorDate] by [deltaMonths] in Jalali (`fa`) or Gregorian (`en`).
  static DateTime shiftMonth({
    required DateTime anchorDate,
    required int deltaMonths,
    required String lang,
  }) {
    if (lang == 'fa') {
      final j = Jalali.fromDateTime(anchorDate.toLocal());
      final totalMonths = (j.year * 12 + (j.month - 1)) + deltaMonths;
      final newYear = totalMonths ~/ 12;
      final newMonth = (totalMonths % 12) + 1;
      return Jalali(newYear, newMonth, 1).toDateTime();
    }
    final local = anchorDate.toLocal();
    return DateTime(local.year, local.month + deltaMonths, 1);
  }
}
