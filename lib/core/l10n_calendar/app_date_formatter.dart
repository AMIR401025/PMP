import 'package:intl/intl.dart';
import 'package:shamsi_date/shamsi_date.dart';

/// Formats and converts dates strictly in Jalali (Shamsi) when [lang] is `'fa'`
/// and strictly in Gregorian when [lang] is `'en'`.
class AppDateFormatter {
  const AppDateFormatter._();

  static const List<String> persianMonths = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  static const List<String> persianWeekdays = [
    'دوشنبه',
    'سه‌شنبه',
    'چهارشنبه',
    'پنج‌شنبه',
    'جمعه',
    'شنبه',
    'یک‌شنبه',
  ];

  static const List<String> persianWeekdayShort = [
    'ش',
    'ی',
    'د',
    'س',
    'چ',
    'پ',
    'ج',
  ];

  static const List<String> englishWeekdayShort = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  /// Converts ASCII digits (`0-9`) to Persian digits (`۰-۹`) for `'fa'`.
  static String localizeDigits(String input, String lang) {
    if (lang != 'fa') return input;
    const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 48 && rune <= 57) {
        buffer.write(persianDigits[rune - 48]);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  /// Full localized date (e.g., `یک‌شنبه ۶ دی ۱۴۰۵` or `Sun, Dec 27, 2026`).
  static String formatFullDate(DateTime date, String lang) {
    final local = date.toLocal();
    if (lang == 'fa') {
      final j = Jalali.fromDateTime(local);
      final weekday = persianWeekdays[local.weekday - 1];
      final month = persianMonths[j.month - 1];
      return localizeDigits('$weekday ${j.day} $month ${j.year}', lang);
    }
    return DateFormat('EEE, MMM d, y').format(local);
  }

  /// Compact localized date (e.g., `۶ دی` or `Dec 27`).
  static String formatShortDate(DateTime date, String lang) {
    final local = date.toLocal();
    if (lang == 'fa') {
      final j = Jalali.fromDateTime(local);
      final month = persianMonths[j.month - 1];
      return localizeDigits('${j.day} $month', lang);
    }
    return DateFormat('MMM d').format(local);
  }

  /// Month and year title for calendar headers (e.g., `دی ۱۴۰۵` or `December 2026`).
  static String formatMonthYear(DateTime date, String lang) {
    final local = date.toLocal();
    if (lang == 'fa') {
      final j = Jalali.fromDateTime(local);
      return localizeDigits('${persianMonths[j.month - 1]} ${j.year}', lang);
    }
    return DateFormat('MMMM y').format(local);
  }

  /// Localized date + 24h time (`HH:mm`).
  static String formatDateTime(DateTime date, String lang) {
    final local = date.toLocal();
    final time = DateFormat('HH:mm').format(local);
    final datePart = formatShortDate(local, lang);
    return localizeDigits('$datePart • $time', lang);
  }

  /// Numeric date (`۱۴۰۵/۱۰/۰۶` or `2026-12-27`).
  static String formatNumericDate(DateTime date, String lang) {
    final local = date.toLocal();
    if (lang == 'fa') {
      final j = Jalali.fromDateTime(local);
      final mm = j.month.toString().padLeft(2, '0');
      final dd = j.day.toString().padLeft(2, '0');
      return localizeDigits('${j.year}/$mm/$dd', lang);
    }
    return DateFormat('yyyy-MM-dd').format(local);
  }

  static bool isSameLocalDay(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  static DateTime startOfLocalDay(DateTime date) {
    final local = date.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
}
